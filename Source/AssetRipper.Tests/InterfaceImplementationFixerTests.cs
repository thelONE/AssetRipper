using AsmResolver.DotNet;
using AsmResolver.DotNet.Code.Cil;
using AsmResolver.DotNet.Signatures;
using AsmResolver.PE.DotNet.Cil;
using AsmResolver.PE.DotNet.Metadata.Tables;
using AssetRipper.Import.Structure.Assembly.Managers;

namespace AssetRipper.Tests;

/// <summary>
/// Il2CppDumper dummy assemblies contain explicit interface implementations by name only,
/// with no MethodImpl (.override) entries. Mono refuses to set up the vtable of such types,
/// which crashes the Unity Editor when it deserializes them. These tests cover the repair pass.
/// </summary>
internal class InterfaceImplementationFixerTests
{
	private const MethodAttributes InterfaceMethodAttributes =
		MethodAttributes.Public | MethodAttributes.Abstract | MethodAttributes.Virtual | MethodAttributes.NewSlot | MethodAttributes.HideBySig;

	private const MethodAttributes ExplicitImplementationAttributes =
		MethodAttributes.Private | MethodAttributes.Virtual | MethodAttributes.NewSlot | MethodAttributes.Final | MethodAttributes.HideBySig;

	[Test]
	public void ExplicitlyNamedMethodGetsOverrideEntry()
	{
		ModuleDefinition module = CreateModule();
		TypeDefinition iface = CreateInterface(module, "IFoo");
		MethodDefinition ifaceMethod = AddMethod(iface, "Bar", InterfaceMethodAttributes, MethodSignature.CreateInstance(module.CorLibTypeFactory.Void));

		TypeDefinition type = CreateClass(module, "Foo", iface);
		// Il2CppDumper emits the explicit implementation as a plain private virtual method named after the interface.
		MethodDefinition explicitImpl = AddMethod(type, "Test.IFoo.Bar", ExplicitImplementationAttributes,
			MethodSignature.CreateInstance(module.CorLibTypeFactory.Void), withBody: true);

		Assert.That(type.MethodImplementations, Is.Empty);

		InterfaceImplementationFixer.Fix(module);

		Assert.That(type.MethodImplementations, Has.Count.EqualTo(1));
		MethodImplementation impl = type.MethodImplementations[0];
		Assert.That(impl.Body, Is.SameAs(explicitImpl));
		Assert.That(impl.Declaration?.Name, Is.EqualTo(ifaceMethod.Name));
		Assert.That(impl.Declaration?.DeclaringType?.FullName, Is.EqualTo(iface.FullName));
		Assert.That(type.Methods, Has.Count.EqualTo(1), "No stub should be injected when a candidate exists.");
		AssertWritable(module);
	}

	[Test]
	public void NonVirtualSameNameMethodIsMadeVirtualAndOverridden()
	{
		ModuleDefinition module = CreateModule();
		TypeDefinition iface = CreateInterface(module, "IFoo");
		AddMethod(iface, "MoveNext", InterfaceMethodAttributes, MethodSignature.CreateInstance(module.CorLibTypeFactory.Boolean));

		TypeDefinition type = CreateClass(module, "StateMachine", iface);
		MethodDefinition candidate = AddMethod(type, "MoveNext", MethodAttributes.Private | MethodAttributes.HideBySig,
			MethodSignature.CreateInstance(module.CorLibTypeFactory.Boolean), withBody: true);

		InterfaceImplementationFixer.Fix(module);

		Assert.That(type.MethodImplementations, Has.Count.EqualTo(1));
		Assert.That(type.MethodImplementations[0].Body, Is.SameAs(candidate));
		Assert.That(candidate.IsVirtual, Is.True);
		Assert.That(candidate.IsFinal, Is.True);
		Assert.That(candidate.IsNewSlot, Is.True);
		AssertWritable(module);
	}

	[Test]
	public void MissingImplementationGetsStub()
	{
		ModuleDefinition module = CreateModule();
		TypeDefinition iface = CreateInterface(module, "IFoo");
		AddMethod(iface, "GetValue", InterfaceMethodAttributes, MethodSignature.CreateInstance(module.CorLibTypeFactory.Int32, module.CorLibTypeFactory.String));
		AddMethod(iface, "GetObject", InterfaceMethodAttributes, MethodSignature.CreateInstance(module.CorLibTypeFactory.Object));
		AddMethod(iface, "DoNothing", InterfaceMethodAttributes, MethodSignature.CreateInstance(module.CorLibTypeFactory.Void));

		TypeDefinition type = CreateClass(module, "Empty", iface);

		InterfaceImplementationFixer.Fix(module);

		Assert.That(type.MethodImplementations, Has.Count.EqualTo(3));
		Assert.That(type.Methods, Has.Count.EqualTo(3));
		foreach (MethodDefinition stub in type.Methods)
		{
			Assert.That(stub.IsPrivate, Is.True);
			Assert.That(stub.IsVirtual, Is.True);
			Assert.That(stub.IsFinal, Is.True);
			Assert.That(stub.CilMethodBody, Is.Not.Null);
			Assert.That(stub.CilMethodBody!.Instructions[^1].OpCode, Is.EqualTo(CilOpCodes.Ret));
		}
		Assert.That(type.Methods.Select(m => m.Name?.Value), Is.EquivalentTo(new[] { "Test.IFoo.GetValue", "Test.IFoo.GetObject", "Test.IFoo.DoNothing" }));
		AssertWritable(module);
	}

	[Test]
	public void GenericInterfaceInstantiationIsHandled()
	{
		ModuleDefinition module = CreateModule();
		TypeDefinition iface = CreateInterface(module, "IGen`1");
		iface.GenericParameters.Add(new GenericParameter("T"));
		AddMethod(iface, "Get", InterfaceMethodAttributes, MethodSignature.CreateInstance(new GenericParameterSignature(GenericParameterType.Type, 0)));

		GenericInstanceTypeSignature closed = iface.MakeGenericInstanceType(module.CorLibTypeFactory.Int32);
		TypeDefinition type = CreateClass(module, "IntHolder", closed.ToTypeDefOrRef());
		// C# style explicit implementation name for a generic interface, carrying the closed signature.
		MethodDefinition explicitImpl = AddMethod(type, "Test.IGen<System.Int32>.Get", ExplicitImplementationAttributes,
			MethodSignature.CreateInstance(module.CorLibTypeFactory.Int32), withBody: true);

		InterfaceImplementationFixer.Fix(module);

		Assert.That(type.MethodImplementations, Has.Count.EqualTo(1));
		Assert.That(type.MethodImplementations[0].Body, Is.SameAs(explicitImpl));
		Assert.That(type.MethodImplementations[0].Declaration?.DeclaringType, Is.InstanceOf<TypeSpecification>());
		Assert.That(type.Methods, Has.Count.EqualTo(1));
		AssertWritable(module);
	}

	[Test]
	public void InheritedInterfaceIsResolvedThroughGenericParent()
	{
		// class Foo : IChild<int>, where IChild<T> : IParent<T>; IParent<T>.Get() is only implemented by explicit name.
		ModuleDefinition module = CreateModule();
		TypeDefinition parent = CreateInterface(module, "IParent`1");
		parent.GenericParameters.Add(new GenericParameter("T"));
		AddMethod(parent, "Get", InterfaceMethodAttributes, MethodSignature.CreateInstance(new GenericParameterSignature(GenericParameterType.Type, 0)));

		TypeDefinition child = CreateInterface(module, "IChild`1");
		child.GenericParameters.Add(new GenericParameter("T"));
		child.Interfaces.Add(new InterfaceImplementation(parent.MakeGenericInstanceType(new GenericParameterSignature(GenericParameterType.Type, 0)).ToTypeDefOrRef()));

		TypeDefinition type = CreateClass(module, "Foo", child.MakeGenericInstanceType(module.CorLibTypeFactory.Int32).ToTypeDefOrRef());
		MethodDefinition explicitImpl = AddMethod(type, "Test.IParent<System.Int32>.Get", ExplicitImplementationAttributes,
			MethodSignature.CreateInstance(module.CorLibTypeFactory.Int32), withBody: true);

		InterfaceImplementationFixer.Fix(module);

		Assert.That(type.MethodImplementations, Has.Count.EqualTo(1));
		Assert.That(type.MethodImplementations[0].Body, Is.SameAs(explicitImpl));
		Assert.That(type.Methods, Has.Count.EqualTo(1));
		AssertWritable(module);
	}

	[Test]
	public void AlreadyCorrectTypesAreUntouched()
	{
		ModuleDefinition module = CreateModule();
		TypeDefinition iface = CreateInterface(module, "IFoo");
		AddMethod(iface, "Bar", InterfaceMethodAttributes, MethodSignature.CreateInstance(module.CorLibTypeFactory.Void));

		TypeDefinition type = CreateClass(module, "Foo", iface);
		AddMethod(type, "Bar", MethodAttributes.Public | MethodAttributes.Virtual | MethodAttributes.NewSlot | MethodAttributes.Final | MethodAttributes.HideBySig,
			MethodSignature.CreateInstance(module.CorLibTypeFactory.Void), withBody: true);

		InterfaceImplementationFixer.Fix(module);

		Assert.That(type.MethodImplementations, Is.Empty);
		Assert.That(type.Methods, Has.Count.EqualTo(1));
	}

	private static ModuleDefinition CreateModule()
	{
		return new ModuleDefinition("Test.dll", KnownCorLibs.MsCorLib_v4_0_0_0);
	}

	private static TypeDefinition CreateInterface(ModuleDefinition module, string name)
	{
		TypeDefinition type = new TypeDefinition("Test", name, TypeAttributes.Public | TypeAttributes.Interface | TypeAttributes.Abstract);
		module.TopLevelTypes.Add(type);
		return type;
	}

	private static TypeDefinition CreateClass(ModuleDefinition module, string name, ITypeDefOrRef iface)
	{
		TypeDefinition type = new TypeDefinition("Test", name, TypeAttributes.Public | TypeAttributes.Class, module.CorLibTypeFactory.Object.ToTypeDefOrRef());
		type.Interfaces.Add(new InterfaceImplementation(iface));
		module.TopLevelTypes.Add(type);
		return type;
	}

	private static MethodDefinition AddMethod(TypeDefinition type, string name, MethodAttributes attributes, MethodSignature signature, bool withBody = false)
	{
		MethodDefinition method = new MethodDefinition(name, attributes, signature);
		if (withBody)
		{
			CilMethodBody body = new CilMethodBody();
			if (signature.ReturnType.ElementType != ElementType.Void)
			{
				body.Instructions.Add(CilOpCodes.Ldc_I4_0);
			}
			body.Instructions.Add(CilOpCodes.Ret);
			method.CilMethodBody = body;
		}
		type.Methods.Add(method);
		return method;
	}

	private static void AssertWritable(ModuleDefinition module)
	{
		using MemoryStream stream = new();
		Assert.DoesNotThrow(() => module.Write(stream));
		Assert.That(stream.Length, Is.GreaterThan(0));
	}
}
