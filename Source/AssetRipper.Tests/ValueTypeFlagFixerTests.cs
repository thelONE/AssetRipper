using AsmResolver.DotNet;
using AsmResolver.DotNet.Signatures;
using AsmResolver.PE.DotNet.Metadata.Tables;
using AssetRipper.Import.Structure.Assembly.Managers;

namespace AssetRipper.Tests;

/// <summary>
/// Il2CppDumper sometimes encodes a struct as ELEMENT_TYPE_CLASS (or a class as ELEMENT_TYPE_VALUETYPE)
/// inside type signatures, most often for generic arguments. Mono rejects such signatures with
/// "Expected reference type but got type kind 17", and the Unity Editor then unloads the whole assembly.
/// </summary>
internal class ValueTypeFlagFixerTests
{
	[Test]
	public void StructGenericArgumentInBaseTypeIsCorrected()
	{
		ModuleDefinition module = CreateModule(out TypeDefinition @struct, out TypeDefinition genericClass);
		// class Derived : Generic<Struct>, but Struct is wrongly encoded as a reference type.
		GenericInstanceTypeSignature baseSignature = new GenericInstanceTypeSignature(genericClass, false, new TypeDefOrRefSignature(@struct, isValueType: false));
		TypeDefinition derived = new TypeDefinition("Test", "Derived", TypeAttributes.Public | TypeAttributes.Class, baseSignature.ToTypeDefOrRef());
		module.TopLevelTypes.Add(derived);

		int fixedCount = ValueTypeFlagFixer.Fix(module);

		Assert.That(fixedCount, Is.EqualTo(1));
		GenericInstanceTypeSignature result = (GenericInstanceTypeSignature)((TypeSpecification)derived.BaseType!).Signature!;
		Assert.That(result.TypeArguments[0].IsValueType, Is.True);
		Assert.That(result.IsValueType, Is.False);
	}

	[Test]
	public void FlagsInFieldsMethodsInterfacesAndOverridesAreCorrected()
	{
		ModuleDefinition module = CreateModule(out TypeDefinition @struct, out TypeDefinition genericClass);
		TypeDefinition iface = new TypeDefinition("Test", "IGen`1", TypeAttributes.Public | TypeAttributes.Interface | TypeAttributes.Abstract);
		iface.GenericParameters.Add(new GenericParameter("T"));
		module.TopLevelTypes.Add(iface);

		TypeDefinition type = new TypeDefinition("Test", "Holder", TypeAttributes.Public | TypeAttributes.Class, module.CorLibTypeFactory.Object.ToTypeDefOrRef());
		module.TopLevelTypes.Add(type);
		TypeSignature wrongStruct = new TypeDefOrRefSignature(@struct, isValueType: false);
		TypeSignature wrongClass = new TypeDefOrRefSignature(genericClass, isValueType: true);

		type.Interfaces.Add(new InterfaceImplementation(new GenericInstanceTypeSignature(iface, false, wrongStruct).ToTypeDefOrRef()));
		type.Fields.Add(new FieldDefinition("field", FieldAttributes.Public, new FieldSignature(wrongStruct)));
		type.Fields.Add(new FieldDefinition("array", FieldAttributes.Public, new FieldSignature(wrongStruct.MakeSzArrayType())));
		type.Fields.Add(new FieldDefinition("classField", FieldAttributes.Public, new FieldSignature(wrongClass)));
		type.Methods.Add(new MethodDefinition("Method", MethodAttributes.Public, MethodSignature.CreateInstance(wrongStruct, wrongStruct.MakeByReferenceType())));

		int fixedCount = ValueTypeFlagFixer.Fix(module);

		Assert.That(fixedCount, Is.EqualTo(6));
		Assert.That(((GenericInstanceTypeSignature)((TypeSpecification)type.Interfaces[0].Interface!).Signature!).TypeArguments[0].IsValueType, Is.True);
		Assert.That(type.Fields[0].Signature!.FieldType.IsValueType, Is.True);
		Assert.That(((SzArrayTypeSignature)type.Fields[1].Signature!.FieldType).BaseType.IsValueType, Is.True);
		Assert.That(type.Fields[2].Signature!.FieldType.IsValueType, Is.False);
		Assert.That(type.Methods[0].Signature!.ReturnType.IsValueType, Is.True);
		Assert.That(((ByReferenceTypeSignature)type.Methods[0].Signature!.ParameterTypes[0]).BaseType.IsValueType, Is.True);
	}

	[Test]
	public void CorrectSignaturesAreLeftAlone()
	{
		ModuleDefinition module = CreateModule(out TypeDefinition @struct, out TypeDefinition genericClass);
		TypeDefinition type = new TypeDefinition("Test", "Holder", TypeAttributes.Public | TypeAttributes.Class, module.CorLibTypeFactory.Object.ToTypeDefOrRef());
		module.TopLevelTypes.Add(type);
		type.Fields.Add(new FieldDefinition("field", FieldAttributes.Public, new FieldSignature(@struct.ToTypeSignature(isValueType: true))));
		type.Fields.Add(new FieldDefinition("generic", FieldAttributes.Public, new FieldSignature(genericClass.MakeGenericInstanceType(module.CorLibTypeFactory.Int32))));

		Assert.That(ValueTypeFlagFixer.Fix(module), Is.EqualTo(0));
	}

	private static ModuleDefinition CreateModule(out TypeDefinition @struct, out TypeDefinition genericClass)
	{
		ModuleDefinition module = new ModuleDefinition("Test.dll", KnownCorLibs.MsCorLib_v4_0_0_0);
		@struct = new TypeDefinition("Test", "Struct", TypeAttributes.Public | TypeAttributes.SequentialLayout | TypeAttributes.Sealed,
			module.CorLibTypeFactory.CorLibScope.CreateTypeReference("System", "ValueType").ImportWith(module.DefaultImporter));
		module.TopLevelTypes.Add(@struct);
		genericClass = new TypeDefinition("Test", "Generic`1", TypeAttributes.Public | TypeAttributes.Class, module.CorLibTypeFactory.Object.ToTypeDefOrRef());
		genericClass.GenericParameters.Add(new GenericParameter("T"));
		module.TopLevelTypes.Add(genericClass);
		return module;
	}
}
