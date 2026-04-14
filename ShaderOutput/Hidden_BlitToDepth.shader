Shader "Hidden/BlitToDepth" {
	Properties {
		_MainTex ("Texture", any) = "" {}
		_Color ("Multiplicative color", Vector) = (1,1,1,1)
	}
	SubShader {
		Pass {
			ZTest Always
			Cull Off
			ColorMask 0
		}
	}
}
