using AssetRipper.SourceGenerated.Extensions.Enums.Shader.GpuProgramType;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Extracted GPU program bytecode with its platform identifier.
/// </summary>
public sealed class ShaderProgramData
{
	public required ShaderGpuProgramType ProgramType { get; init; }
	public required byte[] Bytecode { get; init; }
	public string[] GlobalKeywords { get; init; } = [];
	public string[] LocalKeywords { get; init; } = [];
}
