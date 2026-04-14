using AssetRipper.Assets;
using AssetRipper.Assets.Cloning;
using AssetRipper.Import.Logging;
using AssetRipper.IO.Files;
using AssetRipper.SourceGenerated.Classes.ClassID_213;
using AssetRipper.SourceGenerated.Classes.ClassID_28;
using AssetRipper.SourceGenerated.Classes.ClassID_687078895;
using AssetRipper.SourceGenerated.Extensions;
using AssetRipper.SourceGenerated.Subclasses.SecondarySpriteTexture;
using AssetRipper.SourceGenerated.Subclasses.SpriteAtlasData;
using AssetRipper.SourceGenerated.Subclasses.SpriteRenderData;
using System.Drawing;
using System.Numerics;

namespace AssetRipper.Processing.Textures;

public sealed partial class SpriteProcessor : IAssetProcessor
{
	public void Process(GameData gameData)
	{
		// Phase 1: Build a global RenderDataKey -> (atlas, atlasData) lookup.
		// This is needed because many sprites (especially in Android games with split APKs)
		// have a null m_SpriteAtlas PPtr but still carry a valid RenderDataKey that matches
		// an entry in some SpriteAtlas's RenderDataMap.
		Dictionary<string, (ISpriteAtlas atlas, ISpriteAtlasData data)> renderDataKeyLookup = new();
		foreach (IUnityObjectBase asset in EnumerateGameAssets(gameData))
		{
			if (asset is ISpriteAtlas atlas && atlas.RenderDataMap.Count > 0)
			{
				foreach (var kvp in atlas.RenderDataMap)
				{
					renderDataKeyLookup.TryAdd($"{kvp.Key}", (atlas, kvp.Value));
				}
			}
		}

		// Phase 2: Process sprites and textures.
		ObjectFactory factory = new ObjectFactory(gameData);
		int resolvedByKeyCount = 0;
		foreach (IUnityObjectBase asset in EnumerateGameAssets(gameData))
		{
			if (asset is ITexture2D texture)
			{
				if (texture.MainAsset is null)
				{
					factory.GetOrCreate(texture);
				}
			}
			else if (asset is ISprite sprite)
			{
				// Try to resolve the atlas reference for orphaned sprites via RenderDataKey.
				// In many games, the sprite's m_SpriteAtlas PPtr is serialized as null
				// (fileID=0, pathID=0) because Unity resolves it at runtime.
				// We recover the link here using the RenderDataKey.
				if (sprite.SpriteAtlasP is null
					&& sprite.TryGetTexture() is null
					&& sprite.Has_RenderDataKey()
					&& renderDataKeyLookup.TryGetValue($"{sprite.RenderDataKey}", out var match))
				{
					resolvedByKeyCount++;
					// Recover the sprite's RD from the atlas data, and register it
					// with the atlas's texture for proper export.
					RecoverSpriteFromAtlasData(sprite, match.atlas, match.data);
					ITexture2D? atlasTexture = match.data.Texture.TryGetAsset(match.atlas.Collection);
					if (atlasTexture is not null)
					{
						SpriteInformationObject spriteInformationObject = factory.GetOrCreate(atlasTexture);
						spriteInformationObject.AddToDictionary(sprite, match.atlas);
					}
				}
				else
				{
					ITexture2D? spriteTexture = sprite.TryGetTexture();
					if (spriteTexture is not null)
					{
						ISpriteAtlas? atlas = sprite.SpriteAtlasP;
						SpriteInformationObject spriteInformationObject = factory.GetOrCreate(spriteTexture);
						spriteInformationObject.AddToDictionary(sprite, atlas);
					}

					ProcessSprite(sprite);
				}

				// Handle atlas-referenced sprites that went through the PackedSprites path
				// (these already have SpriteAtlasP set and are processed by the else branch above)
			}
			else if (asset is ISpriteAtlas atlas && atlas.RenderDataMap.Count > 0)
			{
				foreach (ISprite packedSprite in atlas.PackedSpritesP.WhereNotNull())
				{
					if (TryGetPackedSpriteTexture(atlas, packedSprite, out ITexture2D? spriteTexture))
					{
						SpriteInformationObject spriteInformationObject = factory.GetOrCreate(spriteTexture);
						spriteInformationObject.AddToDictionary(packedSprite, atlas);
					}
				}
			}
		}

		if (resolvedByKeyCount > 0)
		{
			Logger.Log(LogType.Info, LogCategory.Processing,
				$"Resolved {resolvedByKeyCount} orphaned sprites via RenderDataKey lookup");
		}

		foreach (SpriteInformationObject asset in factory.Assets)
		{
			asset.SetMainAsset();
		}
	}

	private static IEnumerable<IUnityObjectBase> EnumerateGameAssets(GameData gameData)
	{
		return gameData.GameBundle
			.FetchAssetCollections()
			.Where(c => !SpecialFileNames.IsDefaultResourceOrBuiltinExtra(c.Name))
			.SelectMany(c => c);
	}

	/// <summary>
	/// Recovers a sprite's render data from the atlas data found via RenderDataKey lookup,
	/// then processes the sprite's coordinates. This handles the case where the sprite's
	/// m_SpriteAtlas PPtr is null but the RenderDataKey matches an atlas entry.
	/// </summary>
	private static void RecoverSpriteFromAtlasData(ISprite sprite, ISpriteAtlas atlas, ISpriteAtlasData spriteData)
	{
		PPtrConverter converter = new PPtrConverter(atlas, sprite);
		ISpriteRenderData m_RD = sprite.RD;
		m_RD.Texture.CopyValues(spriteData.Texture, converter);
		if (m_RD.Has_AlphaTexture())
		{
			m_RD.AlphaTexture.CopyValues(spriteData.AlphaTexture, converter);
		}
		m_RD.TextureRect.CopyValues(spriteData.TextureRect);
		if (m_RD.Has_AtlasRectOffset() && spriteData.Has_AtlasRectOffset())
		{
			m_RD.AtlasRectOffset.CopyValues(spriteData.AtlasRectOffset);
		}
		m_RD.SettingsRaw = spriteData.SettingsRaw;
		if (m_RD.Has_UvTransform())
		{
			m_RD.UvTransform.CopyValues(spriteData.UvTransform);
		}
		m_RD.DownscaleMultiplier = spriteData.DownscaleMultiplier;
		if (m_RD.Has_SecondaryTextures() && spriteData.Has_SecondaryTextures())
		{
			m_RD.SecondaryTextures.Clear();
			foreach (SecondarySpriteTexture spt in spriteData.SecondaryTextures)
			{
				m_RD.SecondaryTextures.AddNew().CopyValues(spt, converter);
			}
		}

		// Clear the atlas reference to prevent Unity Editor from trying to re-pack.
		sprite.SpriteAtlasP = null;
		sprite.AtlasTags?.Clear();

		// Recalculate sprite coordinates with regard to the atlas.
		sprite.GetSpriteCoordinatesInAtlas(atlas, out RectangleF rect, out Vector2 pivot, out Vector4 border);
		sprite.Rect.CopyValues(rect);
		sprite.Pivot?.CopyValues(pivot);
		sprite.Border?.CopyValues(border);

		sprite.Offset.X = (pivot.X - 0.5f) * rect.Width;
		sprite.Offset.Y = (pivot.Y - 0.5f) * rect.Height;

		sprite.RD.TextureRectOffset.X = sprite.RD.TextureRect.X - rect.X;
		sprite.RD.TextureRectOffset.Y = sprite.RD.TextureRect.Y - rect.Y;
	}

	private static bool TryGetPackedSpriteTexture(ISpriteAtlas atlas, ISprite packedSprite, [NotNullWhen(true)] out ITexture2D? spriteTexture)
	{
		if (packedSprite.Has_RenderDataKey() && atlas.RenderDataMap.TryGetValue(packedSprite.RenderDataKey, out ISpriteAtlasData? atlasData))
		{
			spriteTexture = atlasData.Texture.TryGetAsset(atlas.Collection);
		}
		else
		{
			spriteTexture = null;
		}
		return spriteTexture is not null;
	}

	private static void ProcessSprite(ISprite sprite)
	{
		// SpriteAtlas is a new feature since Unity 2017.
		// For older versions of Unity, SpriteAtlas doesn't exist,
		// and the correct metadata of Sprite is stored in the m_RD field.
		// Otherwise, if a SpriteAtlas reference is serialized into this sprite,
		// we must recover the m_RD field of the sprite from the SpriteAtlas.
		ISpriteAtlas? atlas = sprite.SpriteAtlasP;
		if (atlas is not null)
		{
			if (sprite.Has_RenderDataKey() &&
				atlas.RenderDataMap.TryGetValue(sprite.RenderDataKey, out ISpriteAtlasData? spriteData))
			{
				PPtrConverter converter = new PPtrConverter(atlas, sprite);
				ISpriteRenderData m_RD = sprite.RD;
				m_RD.Texture.CopyValues(spriteData.Texture, converter);
				if (m_RD.Has_AlphaTexture())
				{
					m_RD.AlphaTexture.CopyValues(spriteData.AlphaTexture, converter);
				}
				m_RD.TextureRect.CopyValues(spriteData.TextureRect);
				if (m_RD.Has_AtlasRectOffset() && spriteData.Has_AtlasRectOffset())
				{
					m_RD.AtlasRectOffset.CopyValues(spriteData.AtlasRectOffset);
				}
				m_RD.SettingsRaw = spriteData.SettingsRaw;
				if (m_RD.Has_UvTransform())
				{
					m_RD.UvTransform.CopyValues(spriteData.UvTransform);
				}
				m_RD.DownscaleMultiplier = spriteData.DownscaleMultiplier;
				if (m_RD.Has_SecondaryTextures() && spriteData.Has_SecondaryTextures())
				{
					m_RD.SecondaryTextures.Clear();
					foreach (SecondarySpriteTexture spt in spriteData.SecondaryTextures)
					{
						m_RD.SecondaryTextures.AddNew().CopyValues(spt, converter);
					}
				}
			}

			// Must clear the reference to SpriteAtlas, since Unity Editor will crash trying to pack an already-packed sprite otherwise.
			sprite.SpriteAtlasP = null;
			sprite.AtlasTags?.Clear();
		}

		// Some sprite properties must be recalculated with regard to SpriteAtlas. See the comments inside the following method.
		sprite.GetSpriteCoordinatesInAtlas(atlas, out RectangleF rect, out Vector2 pivot, out Vector4 border);
		sprite.Rect.CopyValues(rect);
		sprite.Pivot?.CopyValues(pivot);
		sprite.Border?.CopyValues(border);

		// Calculate and overwrite Offset. It is the offset in pixels of the pivot to the center of Rect.
		sprite.Offset.X = (pivot.X - 0.5f) * rect.Width;
		sprite.Offset.Y = (pivot.Y - 0.5f) * rect.Height;

		// Calculate and overwrite TextureRectOffset. It is the offset in pixels of m_RD.TextureRect to Rect.
		sprite.RD.TextureRectOffset.X = sprite.RD.TextureRect.X - rect.X;
		sprite.RD.TextureRectOffset.Y = sprite.RD.TextureRect.Y - rect.Y;
	}
}
