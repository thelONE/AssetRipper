using AsmResolver.DotNet;
using AsmResolver.DotNet.Code.Cil;
using AsmResolver.DotNet.Signatures;
using AsmResolver.PE.DotNet.Cil;
using AsmResolver.PE.DotNet.Metadata.Tables;

namespace AssetRipper.Import.Structure.Assembly.Managers;

/// <summary>
/// Repairs interface implementations in assemblies produced by Il2CppDumper.
/// </summary>
/// <remarks>
/// Il2CppDumper emits explicit interface implementations as ordinary methods whose name is
/// <c>Namespace.Interface.Method</c>, but it never writes MethodImpl (<c>.override</c>) rows.
/// The Mono runtime used by the Unity Editor cannot pair such methods with their interface slot,
/// so vtable setup fails with a <see cref="TypeLoadException"/> and the Editor crashes as soon as it
/// deserializes an array of such objects. This pass adds the missing MethodImpl rows and, when no
/// candidate method exists at all, injects a private stub so that every interface slot is filled.
/// </remarks>
public static class InterfaceImplementationFixer
{
	private const MethodAttributes StubAttributes = MethodAttributes.Private
		| MethodAttributes.Virtual
		| MethodAttributes.NewSlot
		| MethodAttributes.Final
		| MethodAttributes.HideBySig;

	private static SignatureComparer Comparer => SignatureComparer.Default;

	/// <summary>
	/// Repairs every module of every assembly.
	/// </summary>
	/// <returns>The number of MethodImpl rows that were added.</returns>
	public static int Fix(IEnumerable<AssemblyDefinition> assemblies)
	{
		int total = 0;
		foreach (AssemblyDefinition assembly in assemblies)
		{
			foreach (ModuleDefinition module in assembly.Modules)
			{
				total += Fix(module);
			}
		}
		return total;
	}

	/// <summary>
	/// Repairs a single module.
	/// </summary>
	/// <returns>The number of MethodImpl rows that were added.</returns>
	public static int Fix(ModuleDefinition module)
	{
		int added = 0;
		foreach (TypeDefinition type in module.GetAllTypes())
		{
			if (type.IsInterface)
			{
				continue;
			}

			foreach (MissingImplementation missing in FindMissingImplementations(type))
			{
				MethodDefinition target = missing.Candidate ?? InjectStub(module, type, missing);
				EnsureOverridable(target);

				ITypeDefOrRef declaringInterface = module.DefaultImporter.ImportType(missing.Interface);
				MethodSignature declarationSignature = module.DefaultImporter.ImportMethodSignature(missing.InterfaceMethod.Signature!);
				MemberReference declaration = new MemberReference(declaringInterface, missing.InterfaceMethod.Name, declarationSignature);
				// The interface may live in another Il2CppDumper assembly whose signatures carry wrong value type flags.
				ValueTypeFlagFixer.Fix(declaration);
				type.MethodImplementations.Add(new MethodImplementation(declaration, target));
				added++;
			}
		}
		return added;
	}

	private static List<MissingImplementation> FindMissingImplementations(TypeDefinition type)
	{
		List<MissingImplementation> result = new();
		List<ITypeDefOrRef> interfaces = new();
		CollectInterfaces(type, default, interfaces);

		foreach (ITypeDefOrRef iface in interfaces)
		{
			TypeDefinition? interfaceDefinition = iface.Resolve();
			if (interfaceDefinition is null)
			{
				continue;
			}

			GenericContext context = GetGenericContext(iface);
			foreach (MethodDefinition interfaceMethod in interfaceDefinition.Methods)
			{
				if (!interfaceMethod.IsVirtual || interfaceMethod.IsStatic || interfaceMethod.Signature is null)
				{
					continue;
				}

				MethodSignature instantiatedSignature = interfaceMethod.Signature.InstantiateGenericTypes(context);
				if (HasExplicitOverride(type, iface, interfaceMethod) || HasImplicitImplementation(type, interfaceMethod, instantiatedSignature))
				{
					continue;
				}

				MethodDefinition? candidate = FindExplicitlyNamedCandidate(type, interfaceDefinition, interfaceMethod, instantiatedSignature)
					?? FindSameNameCandidate(type, interfaceMethod, instantiatedSignature);
				result.Add(new MissingImplementation(interfaceMethod, iface, instantiatedSignature, candidate));
			}
		}
		return result;
	}

	/// <summary>
	/// Collects the interfaces declared on <paramref name="type"/> and, recursively, the interfaces those extend,
	/// instantiating generic arguments along the way so that <c>ICollection&lt;int&gt;</c> yields <c>IEnumerable&lt;int&gt;</c>.
	/// </summary>
	private static void CollectInterfaces(TypeDefinition type, GenericContext context, List<ITypeDefOrRef> accumulator)
	{
		foreach (InterfaceImplementation implementation in type.Interfaces)
		{
			if (implementation.Interface is null)
			{
				continue;
			}

			ITypeDefOrRef iface = implementation.Interface;
			if (context.Type is not null)
			{
				iface = iface.ToTypeSignature().InstantiateGenericTypes(context).ToTypeDefOrRef();
			}

			if (accumulator.Any(existing => Comparer.Equals(existing, iface)))
			{
				continue;
			}

			accumulator.Add(iface);
			TypeDefinition? definition = iface.Resolve();
			if (definition is not null)
			{
				CollectInterfaces(definition, GetGenericContext(iface), accumulator);
			}
		}
	}

	private static GenericContext GetGenericContext(ITypeDefOrRef iface)
	{
		return iface is TypeSpecification { Signature: GenericInstanceTypeSignature genericInstance }
			? new GenericContext(genericInstance, null)
			: default;
	}

	private static bool HasExplicitOverride(TypeDefinition type, ITypeDefOrRef iface, MethodDefinition interfaceMethod)
	{
		foreach (MethodImplementation implementation in type.MethodImplementations)
		{
			if (implementation.Declaration is { DeclaringType: not null } declaration
				&& declaration.Name == interfaceMethod.Name
				&& Comparer.Equals(declaration.DeclaringType, iface))
			{
				return true;
			}
		}
		return false;
	}

	/// <summary>
	/// A public virtual method with the same name and signature anywhere in the hierarchy implements the slot implicitly.
	/// </summary>
	private static bool HasImplicitImplementation(TypeDefinition type, MethodDefinition interfaceMethod, MethodSignature signature)
	{
		for (TypeDefinition? current = type; current is not null; current = current.BaseType?.Resolve())
		{
			foreach (MethodDefinition method in current.Methods)
			{
				if (method.IsPublic && method.IsVirtual && !method.IsStatic
					&& method.Name == interfaceMethod.Name
					&& method.Signature is not null
					&& Comparer.Equals(method.Signature, signature))
				{
					return true;
				}
			}
		}
		return false;
	}

	/// <summary>
	/// Finds a method named <c>Namespace.Interface.Method</c> (optionally with generic arguments after the interface name).
	/// </summary>
	private static MethodDefinition? FindExplicitlyNamedCandidate(TypeDefinition type, TypeDefinition interfaceDefinition, MethodDefinition interfaceMethod, MethodSignature signature)
	{
		string suffix = "." + interfaceMethod.Name;
		string interfacePrefix = GetInterfacePrefix(interfaceDefinition);
		MethodDefinition? looseMatch = null;
		foreach (MethodDefinition method in type.Methods)
		{
			string name = method.Name?.Value ?? "";
			if (method.IsStatic || method.Signature is null || method.Parameters.Count != interfaceMethod.Parameters.Count || !name.EndsWith(suffix, StringComparison.Ordinal))
			{
				continue;
			}

			string prefix = name[..^suffix.Length];
			int genericStart = prefix.IndexOf('<');
			if (genericStart >= 0)
			{
				prefix = prefix[..genericStart];
			}

			if (prefix != interfacePrefix)
			{
				continue;
			}

			if (Comparer.Equals(method.Signature, signature))
			{
				return method;
			}

			looseMatch ??= method;
		}
		return looseMatch;
	}

	/// <summary>
	/// Finds a non-public or non-virtual method with the exact interface method name and signature, such as the
	/// <c>MoveNext</c> of a compiler generated state machine.
	/// </summary>
	private static MethodDefinition? FindSameNameCandidate(TypeDefinition type, MethodDefinition interfaceMethod, MethodSignature signature)
	{
		foreach (MethodDefinition method in type.Methods)
		{
			if (!method.IsStatic && method.Name == interfaceMethod.Name && method.Signature is not null && Comparer.Equals(method.Signature, signature))
			{
				return method;
			}
		}
		return null;
	}

	private static string GetInterfacePrefix(TypeDefinition interfaceDefinition)
	{
		string name = interfaceDefinition.Name?.Value ?? "";
		int arity = name.IndexOf('`');
		if (arity >= 0)
		{
			name = name[..arity];
		}

		string? ns = interfaceDefinition.Namespace?.Value;
		return string.IsNullOrEmpty(ns) ? name : ns + "." + name;
	}

	private static void EnsureOverridable(MethodDefinition method)
	{
		if (!method.IsVirtual)
		{
			method.Attributes |= MethodAttributes.Virtual | MethodAttributes.NewSlot | MethodAttributes.Final | MethodAttributes.HideBySig;
		}
	}

	/// <summary>
	/// Adds a private method that returns the default value of its return type.
	/// </summary>
	private static MethodDefinition InjectStub(ModuleDefinition module, TypeDefinition type, MissingImplementation missing)
	{
		MethodSignature signature = module.DefaultImporter.ImportMethodSignature(missing.InstantiatedSignature);
		ValueTypeFlagFixer.Fix(signature);
		string name = missing.InterfaceMethod.DeclaringType!.FullName + "." + missing.InterfaceMethod.Name;
		MethodDefinition stub = new MethodDefinition(name, StubAttributes, signature);

		CilMethodBody body = new CilMethodBody();
		TypeSignature returnType = signature.ReturnType;
		if (returnType.ElementType != ElementType.Void)
		{
			CilLocalVariable local = new CilLocalVariable(returnType);
			body.LocalVariables.Add(local);
			body.Instructions.Add(CilOpCodes.Ldloca, local);
			body.Instructions.Add(CilOpCodes.Initobj, returnType.ToTypeDefOrRef());
			body.Instructions.Add(CilOpCodes.Ldloc, local);
		}
		body.Instructions.Add(CilOpCodes.Ret);
		stub.CilMethodBody = body;

		type.Methods.Add(stub);
		return stub;
	}

	private readonly record struct MissingImplementation(
		MethodDefinition InterfaceMethod,
		ITypeDefOrRef Interface,
		MethodSignature InstantiatedSignature,
		MethodDefinition? Candidate);
}
