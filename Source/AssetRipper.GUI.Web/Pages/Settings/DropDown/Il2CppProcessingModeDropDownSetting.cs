using AssetRipper.Import.Configuration;

namespace AssetRipper.GUI.Web.Pages.Settings.DropDown;

public sealed class Il2CppProcessingModeDropDownSetting : DropDownSetting<Il2CppProcessingMode>
{
	public static Il2CppProcessingModeDropDownSetting Instance { get; } = new();

	public override string Title => nameof(Il2CppProcessingMode);

	protected override string GetDisplayName(Il2CppProcessingMode value) => value switch
	{
		Il2CppProcessingMode.Auto => "Auto (prefer Il2CppDumper)",
		Il2CppProcessingMode.Il2CppDumper => "Il2CppDumper",
		Il2CppProcessingMode.Cpp2IL => "Cpp2IL",
		_ => base.GetDisplayName(value),
	};

	protected override string? GetDescription(Il2CppProcessingMode value) => value switch
	{
		Il2CppProcessingMode.Auto => "Automatically select the best tool. Uses Il2CppDumper if available, falls back to Cpp2IL.",
		Il2CppProcessingMode.Il2CppDumper => "Use Il2CppDumper to generate dummy DLLs. Provides better type definitions for MonoBehaviour serialization.",
		Il2CppProcessingMode.Cpp2IL => "Use the original Cpp2IL processing. May have incomplete type definitions.",
		_ => null,
	};
}
