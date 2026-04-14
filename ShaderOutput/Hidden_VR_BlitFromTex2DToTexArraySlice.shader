Shader "Hidden/VR/BlitFromTex2DToTexArraySlice" {
	Properties {
		_MainTex ("Texture", 2D) = "" {}
	}
	SubShader {
		Pass {
			ZTest Always
			ZWrite Off
			Cull Off
		}
	}
	SubShader {
		Pass {
			ZTest Always
			ZWrite Off
			Cull Off
		}
	}
}
