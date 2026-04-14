Shader "Hidden/BlitToDepth_MSAA" {
	Properties {
		_MainTex ("DepthTexture", any) = "" {}
	}
	SubShader {
		Pass {
			ZTest Always
			Cull Off
			ColorMask 0
		}
	}
}
