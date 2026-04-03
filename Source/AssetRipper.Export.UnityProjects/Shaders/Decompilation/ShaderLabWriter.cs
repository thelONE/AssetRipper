using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.SerializedShader;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Subclasses.SerializedProperties;
using AssetRipper.SourceGenerated.Subclasses.SerializedProperty;
using AssetRipper.SourceGenerated.Subclasses.SerializedShaderState;
using AssetRipper.SourceGenerated.Subclasses.SerializedSubShader;
using AssetRipper.SourceGenerated.Subclasses.SerializedTagMap;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Generates ShaderLab text from <see cref="IShader"/> ParsedForm metadata,
/// embedding externally-provided HLSL code for each pass.
/// </summary>
public sealed class ShaderLabWriter
{
	private readonly Dictionary<(int subShader, int pass), string> _hlslCode = new();

	/// <summary>
	/// Register HLSL code for a specific pass.
	/// </summary>
	public void SetPassHlsl(int subShaderIndex, int passIndex, string hlsl)
	{
		_hlslCode[(subShaderIndex, passIndex)] = hlsl;
	}

	/// <summary>
	/// Generate the complete ShaderLab text for the given shader.
	/// </summary>
	public string Write(IShader shader)
	{
		using StringWriter sw = new();
		Write(shader, sw);
		return sw.ToString();
	}

	/// <summary>
	/// Generate the complete ShaderLab text for the given shader, writing to the provided <see cref="TextWriter"/>.
	/// </summary>
	public void Write(IShader shader, TextWriter writer)
	{
		if (!shader.Has_ParsedForm())
		{
			writer.Write("// ShaderLab metadata is unavailable for this shader.\n");
			return;
		}

		writer.Write($"Shader \"{shader.ParsedForm.Name}\" {{\n");

		WriteProperties(shader.ParsedForm.PropInfo, writer);

		int subShaderIndex = 0;
		foreach (ISerializedSubShader subShader in shader.ParsedForm.SubShaders)
		{
			WriteSubShader(subShader, subShaderIndex, writer);
			subShaderIndex++;
		}

		if (shader.ParsedForm.FallbackName != string.Empty)
		{
			writer.WriteIndent(1);
			writer.Write($"Fallback \"{shader.ParsedForm.FallbackName}\"\n");
		}

		if (shader.ParsedForm.CustomEditorName != string.Empty)
		{
			writer.WriteIndent(1);
			writer.Write($"CustomEditor \"{shader.ParsedForm.CustomEditorName}\"\n");
		}

		writer.Write("}\n");
	}

	/// <summary>
	/// Write the Properties block. Logic mirrors <see cref="DummyShaderTextExporter"/>.
	/// </summary>
	private static void WriteProperties(ISerializedProperties propInfo, TextWriter writer)
	{
		writer.WriteIndent(1);
		writer.Write("Properties {\n");
		foreach (ISerializedProperty prop in propInfo.Props)
		{
			WriteProperty(prop, writer);
		}
		writer.WriteIndent(1);
		writer.Write("}\n");
	}

	private static void WriteProperty(ISerializedProperty prop, TextWriter writer)
	{
		writer.WriteIndent(2);

		foreach (Utf8String attribute in prop.Attributes)
		{
			writer.Write($"[{attribute}] ");
		}

		SerializedPropertyFlag flags = (SerializedPropertyFlag)prop.Flags;
		if (flags.IsHideInInspector())
		{
			writer.Write("[HideInInspector] ");
		}
		if (flags.IsPerRendererData())
		{
			writer.Write("[PerRendererData] ");
		}
		if (flags.IsNoScaleOffset())
		{
			writer.Write("[NoScaleOffset] ");
		}
		if (flags.IsNormal())
		{
			writer.Write("[Normal] ");
		}
		if (flags.IsHDR())
		{
			writer.Write("[HDR] ");
		}
		if (flags.IsGamma())
		{
			writer.Write("[Gamma] ");
		}

		writer.Write($"{prop.Name} (\"{prop.Description}\", ");

		switch (prop.GetType_())
		{
			case SerializedPropertyType.Color:
			case SerializedPropertyType.Vector:
				writer.Write("Vector");
				break;
			case SerializedPropertyType.Float:
				writer.Write("Float");
				break;
			case SerializedPropertyType.Range:
				writer.Write($"Range({prop.DefValue_1_.ToStringInvariant()}, {prop.DefValue_2_.ToStringInvariant()})");
				break;
			case SerializedPropertyType.Texture:
				writer.Write(prop.DefTexture.TexDim switch
				{
					1 => "any",
					2 => "2D",
					3 => "3D",
					4 => "Cube",
					5 => "2DArray",
					6 => "CubeArray",
					_ => "2D",
				});
				break;
			case SerializedPropertyType.Int:
				writer.Write("Int");
				break;
			default:
				writer.Write("Float");
				break;
		}

		writer.Write(") = ");

		switch (prop.GetType_())
		{
			case SerializedPropertyType.Color:
			case SerializedPropertyType.Vector:
				writer.Write($"({prop.DefValue_0_.ToStringInvariant()},{prop.DefValue_1_.ToStringInvariant()},{prop.DefValue_2_.ToStringInvariant()},{prop.DefValue_3_.ToStringInvariant()})");
				break;
			case SerializedPropertyType.Float:
			case SerializedPropertyType.Range:
			case SerializedPropertyType.Int:
				writer.Write(prop.DefValue_0_.ToStringInvariant());
				break;
			case SerializedPropertyType.Texture:
				writer.Write($"\"{prop.DefTexture.DefaultName}\" {{}}");
				break;
			default:
				writer.Write("0");
				break;
		}

		writer.Write('\n');
	}

	private void WriteSubShader(ISerializedSubShader subShader, int subShaderIndex, TextWriter writer)
	{
		writer.WriteIndent(1);
		writer.Write("SubShader {\n");

		WriteTags(subShader.Tags, 2, writer);

		if (subShader.LOD != 0)
		{
			writer.WriteIndent(2);
			writer.Write($"LOD {subShader.LOD}\n");
		}

		int passIndex = 0;
		foreach (ISerializedPass pass in subShader.Passes)
		{
			SerializedPassType passType = pass.GetType_();
			switch (passType)
			{
				case SerializedPassType.UsePass:
					WriteUsePass(pass, writer);
					break;
				case SerializedPassType.GrabPass:
					WriteGrabPass(pass, writer);
					break;
				default:
					WritePass(pass, subShaderIndex, passIndex, writer);
					break;
			}
			passIndex++;
		}

		writer.WriteIndent(1);
		writer.Write("}\n");
	}

	private static void WriteUsePass(ISerializedPass pass, TextWriter writer)
	{
		writer.WriteIndent(2);
		writer.Write($"UsePass \"{pass.UseName}\"\n");
	}

	private static void WriteGrabPass(ISerializedPass pass, TextWriter writer)
	{
		writer.WriteIndent(2);
		if (pass.TextureName != string.Empty)
		{
			writer.Write($"GrabPass {{ \"{pass.TextureName}\" }}\n");
		}
		else
		{
			writer.Write("GrabPass { }\n");
		}
	}

	private void WritePass(ISerializedPass pass, int subShaderIndex, int passIndex, TextWriter writer)
	{
		writer.WriteIndent(2);
		writer.Write("Pass {\n");

		ISerializedShaderState state = pass.State;

		// Pass name
		if (state.Name_R != string.Empty)
		{
			writer.WriteIndent(3);
			writer.Write($"Name \"{state.Name_R}\"\n");
		}

		// Pass tags
		WriteTags(state.Tags, 3, writer);

		// Render state
		WriteRenderState(state, writer);

		// HLSL code
		if (_hlslCode.TryGetValue((subShaderIndex, passIndex), out string? hlsl) && !string.IsNullOrWhiteSpace(hlsl))
		{
			writer.WriteIndent(3);
			writer.Write("HLSLPROGRAM\n");

			foreach (string line in hlsl.Split('\n'))
			{
				string trimmedLine = line.TrimEnd('\r');
				writer.WriteIndent(3);
				writer.Write(trimmedLine);
				writer.Write('\n');
			}

			writer.WriteIndent(3);
			writer.Write("ENDHLSL\n");
		}

		writer.WriteIndent(2);
		writer.Write("}\n");
	}

	private static void WriteRenderState(ISerializedShaderState state, TextWriter writer)
	{
		ZTest zTest = state.ZTestValue();
		if (!zTest.IsNone() && !zTest.IsLEqual())
		{
			writer.WriteIndent(3);
			writer.Write($"ZTest {zTest}\n");
		}

		ZWrite zWrite = state.ZWriteValue();
		if (zWrite.IsOff())
		{
			writer.WriteIndent(3);
			writer.Write("ZWrite Off\n");
		}

		CullMode cull = state.CullingValue();
		if (!cull.IsBack())
		{
			writer.WriteIndent(3);
			writer.Write($"Cull {cull}\n");
		}

		if (state.AlphaToMaskValue())
		{
			writer.WriteIndent(3);
			writer.Write("AlphaToMask On\n");
		}

		// Offset
		if (!state.OffsetFactor.IsZero() || !state.OffsetUnits.IsZero())
		{
			writer.WriteIndent(3);
			writer.Write($"Offset {state.OffsetFactor.Val.ToStringInvariant()}, {state.OffsetUnits.Val.ToStringInvariant()}\n");
		}
	}

	private static void WriteTags(ISerializedTagMap tagMap, int indent, TextWriter writer)
	{
		if (tagMap.Tags.Count == 0)
		{
			return;
		}

		writer.WriteIndent(indent);
		writer.Write("Tags { ");

		for (int i = 0; i < tagMap.Tags.Count; i++)
		{
			Utf8String key = tagMap.Tags.GetKey(i);
			Utf8String value = tagMap.Tags.GetValue(i);
			writer.Write($"\"{key}\" = \"{value}\" ");
		}

		writer.Write("}\n");
	}
}
