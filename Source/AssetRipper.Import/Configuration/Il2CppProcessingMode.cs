namespace AssetRipper.Import.Configuration;

/// <summary>
/// Specifies which tool to use for processing IL2CPP assemblies.
/// </summary>
public enum Il2CppProcessingMode
{
	/// <summary>
	/// Automatically select the processing tool. Prefers Il2CppDumper if available, falls back to Cpp2IL.
	/// </summary>
	Auto,

	/// <summary>
	/// Force use of Il2CppDumper. Generates dummy DLLs with complete type definitions.
	/// </summary>
	Il2CppDumper,

	/// <summary>
	/// Force use of Cpp2IL. The original processing method.
	/// </summary>
	Cpp2IL,
}
