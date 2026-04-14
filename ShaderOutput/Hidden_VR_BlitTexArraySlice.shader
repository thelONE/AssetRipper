Shader "Hidden/VR/BlitTexArraySlice" {
	Properties {
		_MainTex ("Texture", any) = "" {}
	}
	SubShader {
		Pass {
			ZTest Always
			ZWrite Off
			Cull Off
		}
	}
}
