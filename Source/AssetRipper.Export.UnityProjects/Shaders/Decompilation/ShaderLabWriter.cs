using AssetRipper.SourceGenerated.Classes.ClassID_48;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Extensions.Enums.Shader.SerializedShader;
using AssetRipper.SourceGenerated.Subclasses.SerializedPass;
using AssetRipper.SourceGenerated.Subclasses.SerializedProperties;
using AssetRipper.SourceGenerated.Subclasses.SerializedProperty;
using AssetRipper.SourceGenerated.Subclasses.SerializedShaderState;
using AssetRipper.SourceGenerated.Subclasses.SerializedSubShader;
using AssetRipper.SourceGenerated.Subclasses.SerializedShaderRTBlendState;
using AssetRipper.SourceGenerated.Subclasses.SerializedStencilOp;
using AssetRipper.SourceGenerated.Subclasses.SerializedTagMap;

namespace AssetRipper.Export.UnityProjects.Shaders.Decompilation;

/// <summary>
/// Generates ShaderLab text from <see cref="IShader"/> ParsedForm metadata,
/// embedding externally-provided HLSL code for each pass.
/// </summary>
public sealed class ShaderLabWriter
{
	private readonly Dictionary<(int subShader, int pass), string> _hlslCode = new();
	private readonly Dictionary<(int subShader, int pass), string> _glslComments = new();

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

			// Append preserved GLSL source as a comment block after the pass
			if (_glslComments.TryGetValue((subShaderIndex, passIndex), out string? glsl))
			{
				writer.WriteIndent(2);
				writer.Write("/*--- Original GLSL source (pass ");
				writer.Write(passIndex.ToString());
				writer.Write(") ---\n");
				foreach (string line in glsl.Split('\n'))
				{
					writer.Write(line.TrimEnd('\r'));
					writer.Write('\n');
				}
				writer.Write("--- End of GLSL source ---*/\n");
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

		// Shader code (HLSL or GLSL)
		if (_hlslCode.TryGetValue((subShaderIndex, passIndex), out string? code) && !string.IsNullOrWhiteSpace(code))
		{
			// Detect GLSL: starts with #ifdef VERTEX, #version, or contains gl_ builtins
			bool isGlsl = code.TrimStart().StartsWith("#ifdef VERTEX", StringComparison.Ordinal)
				|| code.TrimStart().StartsWith("#version", StringComparison.Ordinal);

			if (isGlsl)
			{
				// GLSL from compiled Android shaders cannot be loaded by Unity Editor's
				// ShaderLab parser. Emit a minimal placeholder pass instead, and preserve
				// the original GLSL in a comment block for future processing.
				writer.WriteIndent(3);
				writer.Write("HLSLPROGRAM\n");
				writer.WriteIndent(3);
				writer.Write("// Placeholder: original shader was compiled GLSL (not valid ShaderLab).\n");
				writer.WriteIndent(3);
				writer.Write("// See the comment block below this pass for the original GLSL source.\n");
				writer.WriteIndent(3);
				writer.Write("#pragma vertex vert\n");
				writer.WriteIndent(3);
				writer.Write("#pragma fragment frag\n");
				writer.WriteIndent(3);
				writer.Write("#include \"UnityCG.cginc\"\n");
				writer.WriteIndent(3);
				writer.Write("struct appdata { float4 vertex : POSITION; float2 uv : TEXCOORD0; };\n");
				writer.WriteIndent(3);
				writer.Write("struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };\n");
				writer.WriteIndent(3);
				writer.Write("v2f vert(appdata v) { v2f o; o.pos = UnityObjectToClipPos(v.vertex); o.uv = v.uv; return o; }\n");
				writer.WriteIndent(3);
				writer.Write("float4 frag(v2f i) : SV_Target { return float4(1, 0, 1, 1); }\n");
				writer.WriteIndent(3);
				writer.Write("ENDHLSL\n");

				// Store the original GLSL after the pass closing brace so it doesn't
				// interfere with ShaderLab parsing but is still in the file.
				_glslComments[(subShaderIndex, passIndex)] = code;
			}
			else
			{
				writer.WriteIndent(3);
				writer.Write("HLSLPROGRAM\n");

				foreach (string line in code.Split('\n'))
				{
					string trimmedLine = line.TrimEnd('\r');
					writer.WriteIndent(3);
					writer.Write(trimmedLine);
					writer.Write('\n');
				}

				writer.WriteIndent(3);
				writer.Write("ENDHLSL\n");
			}
		}

		writer.WriteIndent(2);
		writer.Write("}\n");
	}

	private static void WriteRenderState(ISerializedShaderState state, TextWriter writer)
	{
		// Blend (RT0, and RT1-7 if separate blend is enabled)
		WriteBlendState(state, writer);

		// ZTest
		ZTest zTest = state.ZTestValue();
		if (!zTest.IsNone() && !zTest.IsLEqual())
		{
			writer.WriteIndent(3);
			writer.Write($"ZTest {zTest}\n");
		}

		// ZWrite
		ZWrite zWrite = state.ZWriteValue();
		if (zWrite.IsOff())
		{
			writer.WriteIndent(3);
			writer.Write("ZWrite Off\n");
		}

		// ZClip
		ZClip zClip = state.ZClipValue();
		if (zClip.IsOff())
		{
			writer.WriteIndent(3);
			writer.Write("ZClip Off\n");
		}

		// Cull
		CullMode cull = state.CullingValue();
		if (!cull.IsBack())
		{
			writer.WriteIndent(3);
			writer.Write($"Cull {cull}\n");
		}

		// AlphaToMask
		if (state.AlphaToMaskValue())
		{
			writer.WriteIndent(3);
			writer.Write("AlphaToMask On\n");
		}

		// Lighting (legacy fixed-function)
		if (state.Lighting)
		{
			writer.WriteIndent(3);
			writer.Write("Lighting On\n");
		}

		// ColorMask (RT0, and RT1-7 if separate blend is enabled)
		WriteColorMask(state, writer);

		// Stencil
		WriteStencil(state, writer);

		// Offset
		if (!state.OffsetFactor.IsZero() || !state.OffsetUnits.IsZero())
		{
			writer.WriteIndent(3);
			writer.Write($"Offset {state.OffsetFactor.Val.ToStringInvariant()}, {state.OffsetUnits.Val.ToStringInvariant()}\n");
		}

		// Fog (legacy fixed-function)
		WriteFog(state, writer);
	}

	private static void WriteBlendState(ISerializedShaderState state, TextWriter writer)
	{
		ISerializedShaderRTBlendState?[] blendStates = [
			state.RtBlend0, state.RtBlend1, state.RtBlend2, state.RtBlend3,
			state.RtBlend4, state.RtBlend5, state.RtBlend6, state.RtBlend7,
		];

		int rtCount = state.RtSeparateBlend ? 8 : 1;

		for (int i = 0; i < rtCount; i++)
		{
			ISerializedShaderRTBlendState? blend = blendStates[i];
			if (blend is null)
			{
				continue;
			}

			BlendMode srcBlend = blend.SrcBlendValue();
			BlendMode dstBlend = blend.DestBlendValue();

			// Skip if default (One Zero = no blending)
			if (srcBlend == BlendMode.One && dstBlend == BlendMode.Zero)
			{
				continue;
			}

			BlendMode srcAlpha = blend.SrcBlendAlphaValue();
			BlendMode dstAlpha = blend.DestBlendAlphaValue();

			string rtSuffix = i > 0 ? $" {i}" : "";

			writer.WriteIndent(3);
			if (srcBlend == srcAlpha && dstBlend == dstAlpha)
			{
				writer.Write($"Blend{rtSuffix} {srcBlend} {dstBlend}\n");
			}
			else
			{
				writer.Write($"Blend{rtSuffix} {srcBlend} {dstBlend}, {srcAlpha} {dstAlpha}\n");
			}

			// BlendOp
			BlendOp blendOp = blend.BlendOpValue();
			BlendOp blendOpAlpha = blend.BlendOpAlphaValue();
			if (!blendOp.IsAdd() || !blendOpAlpha.IsAdd())
			{
				writer.WriteIndent(3);
				if (blendOp == blendOpAlpha)
				{
					writer.Write($"BlendOp{rtSuffix} {blendOp}\n");
				}
				else
				{
					writer.Write($"BlendOp{rtSuffix} {blendOp}, {blendOpAlpha}\n");
				}
			}
		}
	}

	private static void WriteColorMask(ISerializedShaderState state, TextWriter writer)
	{
		ISerializedShaderRTBlendState?[] blendStates = [
			state.RtBlend0, state.RtBlend1, state.RtBlend2, state.RtBlend3,
			state.RtBlend4, state.RtBlend5, state.RtBlend6, state.RtBlend7,
		];

		int rtCount = state.RtSeparateBlend ? 8 : 1;

		for (int i = 0; i < rtCount; i++)
		{
			ISerializedShaderRTBlendState? blend = blendStates[i];
			if (blend is null)
			{
				continue;
			}

			ColorWriteMask mask = blend.ColMaskValue();
			if (mask == ColorWriteMask.All)
			{
				continue; // Default: write all channels
			}

			string rtSuffix = i > 0 ? $" {i}" : "";

			writer.WriteIndent(3);
			writer.Write($"ColorMask{rtSuffix} ");
			if (mask == 0)
			{
				writer.Write('0');
			}
			else
			{
				if (mask.HasFlag(ColorWriteMask.Red)) writer.Write('R');
				if (mask.HasFlag(ColorWriteMask.Green)) writer.Write('G');
				if (mask.HasFlag(ColorWriteMask.Blue)) writer.Write('B');
				if (mask.HasFlag(ColorWriteMask.Alpha)) writer.Write('A');
			}
			writer.Write('\n');
		}
	}

	private static void WriteFog(ISerializedShaderState state, TextWriter writer)
	{
		FogMode fogMode = state.FogModeValue();
		if (fogMode == FogMode.Off || fogMode.IsUnknown())
		{
			return;
		}

		writer.WriteIndent(3);
		writer.Write("Fog {\n");

		writer.WriteIndent(4);
		writer.Write($"Mode {fogMode}\n");

		// FogColor
		if (state.FogColor.X.Val != 0 || state.FogColor.Y.Val != 0 || state.FogColor.Z.Val != 0 || state.FogColor.W.Val != 0)
		{
			writer.WriteIndent(4);
			writer.Write($"Color ({state.FogColor.X.Val.ToStringInvariant()},{state.FogColor.Y.Val.ToStringInvariant()},{state.FogColor.Z.Val.ToStringInvariant()},{state.FogColor.W.Val.ToStringInvariant()})\n");
		}

		// FogDensity
		if (fogMode == FogMode.Exp || fogMode == FogMode.Exp2)
		{
			if (state.FogDensity.Val != 0)
			{
				writer.WriteIndent(4);
				writer.Write($"Density {state.FogDensity.Val.ToStringInvariant()}\n");
			}
		}

		// FogRange
		if (fogMode == FogMode.Linear)
		{
			writer.WriteIndent(4);
			writer.Write($"Range {state.FogStart.Val.ToStringInvariant()}, {state.FogEnd.Val.ToStringInvariant()}\n");
		}

		writer.WriteIndent(3);
		writer.Write("}\n");
	}

	private static void WriteStencil(ISerializedShaderState state, TextWriter writer)
	{
		ISerializedStencilOp stencilOp = state.StencilOp;
		ISerializedStencilOp stencilOpFront = state.StencilOpFront;
		ISerializedStencilOp stencilOpBack = state.StencilOpBack;

		bool hasBase = !stencilOp.IsDefault();
		bool hasFront = !stencilOpFront.IsDefault();
		bool hasBack = !stencilOpBack.IsDefault();

		int stencilRef = (int)state.StencilRef.Val;
		int readMask = (int)state.StencilReadMask.Val;
		int writeMask = (int)state.StencilWriteMask.Val;

		bool hasRefOrMask = stencilRef != 0 || readMask != 255 || writeMask != 255;

		if (!hasBase && !hasFront && !hasBack && !hasRefOrMask)
		{
			return;
		}

		writer.WriteIndent(3);
		writer.Write("Stencil {\n");

		if (stencilRef != 0)
		{
			writer.WriteIndent(4);
			writer.Write($"Ref {stencilRef}\n");
		}
		if (readMask != 255)
		{
			writer.WriteIndent(4);
			writer.Write($"ReadMask {readMask}\n");
		}
		if (writeMask != 255)
		{
			writer.WriteIndent(4);
			writer.Write($"WriteMask {writeMask}\n");
		}

		if (hasBase)
		{
			WriteStencilOp(stencilOp, "", writer);
		}
		if (hasFront)
		{
			WriteStencilOp(stencilOpFront, "Front", writer);
		}
		if (hasBack)
		{
			WriteStencilOp(stencilOpBack, "Back", writer);
		}

		writer.WriteIndent(3);
		writer.Write("}\n");
	}

	private static void WriteStencilOp(ISerializedStencilOp op, string suffix, TextWriter writer)
	{
		StencilComp comp = op.CompValue();
		if (!comp.IsAlways())
		{
			writer.WriteIndent(4);
			writer.Write($"Comp{suffix} {comp}\n");
		}

		StencilOp pass = op.PassValue();
		if (!pass.IsKeep())
		{
			writer.WriteIndent(4);
			writer.Write($"Pass{suffix} {ToShaderLabName(pass)}\n");
		}

		StencilOp fail = op.FailValue();
		if (!fail.IsKeep())
		{
			writer.WriteIndent(4);
			writer.Write($"Fail{suffix} {ToShaderLabName(fail)}\n");
		}

		StencilOp zfail = op.ZFailValue();
		if (!zfail.IsKeep())
		{
			writer.WriteIndent(4);
			writer.Write($"ZFail{suffix} {ToShaderLabName(zfail)}\n");
		}
	}

	/// <summary>
	/// Converts StencilOp enum to ShaderLab syntax name.
	/// Unity ShaderLab uses abbreviated names for some operations.
	/// </summary>
	private static string ToShaderLabName(StencilOp op) => op switch
	{
		StencilOp.Keep => "Keep",
		StencilOp.Zero => "Zero",
		StencilOp.Replace => "Replace",
		StencilOp.IncrementSaturate => "IncrSat",
		StencilOp.DecrementSaturate => "DecrSat",
		StencilOp.Invert => "Invert",
		StencilOp.IncrementWrap => "IncrWrap",
		StencilOp.DecrementWrap => "DecrWrap",
		_ => op.ToString(),
	};

	/// <summary>
	/// Maps internal uppercase tag keys to their correct ShaderLab casing.
	/// Unity serializes tag keys in uppercase, but ShaderLab requires specific casing.
	/// </summary>
	private static readonly Dictionary<string, string> TagKeyMapping = new(StringComparer.OrdinalIgnoreCase)
	{
		["QUEUE"] = "Queue",
		["RENDERTYPE"] = "RenderType",
		["IGNOREPROJECTOR"] = "IgnoreProjector",
		["FORCENOSHADOWCASTING"] = "ForceNoShadowCasting",
		["CANUSESPRITEATLAST"] = "CanUseSpriteAtlas",
		["PREVIEWTYPE"] = "PreviewType",
		["DISABLEBATCHING"] = "DisableBatching",
		["LIGHTMODE"] = "LightMode",
		["PASSFLAGS"] = "PassFlags",
		["REQUIREOPTIONS"] = "RequireOptions",
	};

	private static string NormalizeTagKey(string key)
	{
		return TagKeyMapping.TryGetValue(key, out string? normalized) ? normalized : key;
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
			string key = NormalizeTagKey(tagMap.Tags.GetKey(i).ToString());
			Utf8String value = tagMap.Tags.GetValue(i);
			writer.Write($"\"{key}\" = \"{value}\" ");
		}

		writer.Write("}\n");
	}
}
