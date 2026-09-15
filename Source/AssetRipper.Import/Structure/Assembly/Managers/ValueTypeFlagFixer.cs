using AsmResolver.DotNet;
using AsmResolver.DotNet.Code.Cil;
using AsmResolver.DotNet.Signatures;

namespace AssetRipper.Import.Structure.Assembly.Managers;

/// <summary>
/// Corrects the value type flag of type signatures in assemblies produced by Il2CppDumper.
/// </summary>
/// <remarks>
/// Il2CppDumper sometimes writes a struct with the ELEMENT_TYPE_CLASS prefix (or a class with
/// ELEMENT_TYPE_VALUETYPE), most often for generic arguments such as <c>Generic&lt;Vector3&gt;</c>.
/// Mono refuses to load such types with "Expected reference type but got type kind 17", and the
/// Unity Editor then unloads the entire assembly as broken. This pass resolves every referenced
/// type and rebuilds the signature with the flag the type definition actually has.
/// </remarks>
public static class ValueTypeFlagFixer
{
	/// <summary>
	/// Repairs every module of every assembly.
	/// </summary>
	/// <returns>The number of signatures that were corrected.</returns>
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
	/// <returns>The number of signatures that were corrected.</returns>
	public static int Fix(ModuleDefinition module)
	{
		int count = 0;
		foreach (TypeDefinition type in module.GetAllTypes())
		{
			FixTypeDefOrRef(type.BaseType, ref count);
			foreach (InterfaceImplementation implementation in type.Interfaces)
			{
				FixTypeDefOrRef(implementation.Interface, ref count);
			}
			FixGenericParameters(type.GenericParameters, ref count);
			foreach (MethodImplementation implementation in type.MethodImplementations)
			{
				FixMethodReference(implementation.Declaration, ref count);
				FixMethodReference(implementation.Body, ref count);
			}
			foreach (FieldDefinition field in type.Fields)
			{
				if (field.Signature is { } fieldSignature)
				{
					fieldSignature.FieldType = FixTypeSignature(fieldSignature.FieldType, ref count);
				}
			}
			foreach (MethodDefinition method in type.Methods)
			{
				FixMethodSignature(method.Signature, ref count);
				FixGenericParameters(method.GenericParameters, ref count);
				if (method.CilMethodBody is { } body)
				{
					foreach (CilLocalVariable local in body.LocalVariables)
					{
						local.VariableType = FixTypeSignature(local.VariableType, ref count);
					}
				}
			}
			foreach (PropertyDefinition property in type.Properties)
			{
				FixMethodSignature(property.Signature, ref count);
			}
			foreach (EventDefinition @event in type.Events)
			{
				FixTypeDefOrRef(@event.EventType, ref count);
			}
		}
		return count;
	}

	/// <summary>
	/// Repairs a method reference, including its declaring type and signature.
	/// </summary>
	/// <returns>The number of signatures that were corrected.</returns>
	internal static int Fix(IMethodDefOrRef method)
	{
		int count = 0;
		FixMethodReference(method, ref count);
		return count;
	}

	/// <summary>
	/// Repairs a method signature.
	/// </summary>
	/// <returns>The number of signatures that were corrected.</returns>
	internal static int Fix(MethodSignatureBase signature)
	{
		int count = 0;
		FixMethodSignature(signature, ref count);
		return count;
	}

	private static void FixGenericParameters(IEnumerable<GenericParameter> parameters, ref int count)
	{
		foreach (GenericParameter parameter in parameters)
		{
			foreach (GenericParameterConstraint constraint in parameter.Constraints)
			{
				FixTypeDefOrRef(constraint.Constraint, ref count);
			}
		}
	}

	private static void FixMethodReference(IMethodDefOrRef? method, ref int count)
	{
		if (method is MemberReference reference)
		{
			FixTypeDefOrRef(reference.DeclaringType, ref count);
			FixMethodSignature(reference.Signature as MethodSignatureBase, ref count);
		}
	}

	/// <summary>
	/// Type specifications own their signature, so the corrected signature can be stored in place.
	/// </summary>
	private static void FixTypeDefOrRef(ITypeDefOrRef? type, ref int count)
	{
		if (type is TypeSpecification specification)
		{
			specification.Signature = FixTypeSignature(specification.Signature, ref count);
		}
	}

	private static void FixMethodSignature(MethodSignatureBase? signature, ref int count)
	{
		if (signature is null)
		{
			return;
		}

		signature.ReturnType = FixTypeSignature(signature.ReturnType, ref count);
		FixTypeList(signature.ParameterTypes, ref count);
		FixTypeList(signature.SentinelParameterTypes, ref count);
	}

	private static void FixTypeList(IList<TypeSignature> types, ref int count)
	{
		for (int i = 0; i < types.Count; i++)
		{
			types[i] = FixTypeSignature(types[i], ref count);
		}
	}

	/// <summary>
	/// Returns the signature to use in place of <paramref name="signature"/>. The value type flag is immutable,
	/// so a corrected signature is a new instance; nested signatures are corrected in place.
	/// </summary>
	[return: NotNullIfNotNull(nameof(signature))]
	private static TypeSignature? FixTypeSignature(TypeSignature? signature, ref int count)
	{
		switch (signature)
		{
			case TypeDefOrRefSignature typeDefOrRef:
				{
					TypeDefinition? definition = typeDefOrRef.Type.Resolve();
					if (definition is not null && typeDefOrRef.IsValueType != definition.IsValueType)
					{
						count++;
						return new TypeDefOrRefSignature(typeDefOrRef.Type, definition.IsValueType);
					}
					return typeDefOrRef;
				}
			case GenericInstanceTypeSignature genericInstance:
				{
					FixTypeList(genericInstance.TypeArguments, ref count);
					TypeDefinition? definition = genericInstance.GenericType.Resolve();
					if (definition is not null && genericInstance.IsValueType != definition.IsValueType)
					{
						count++;
						return new GenericInstanceTypeSignature(genericInstance.GenericType, definition.IsValueType, genericInstance.TypeArguments.ToArray());
					}
					return genericInstance;
				}
			case FunctionPointerTypeSignature functionPointer:
				FixMethodSignature(functionPointer.Signature, ref count);
				return functionPointer;
			case TypeSpecificationSignature specification:
				// Arrays, by-ref, pointers, pinned, boxed and custom modifiers all wrap a single base type.
				specification.BaseType = FixTypeSignature(specification.BaseType, ref count);
				return specification;
			default:
				return signature;
		}
	}
}
