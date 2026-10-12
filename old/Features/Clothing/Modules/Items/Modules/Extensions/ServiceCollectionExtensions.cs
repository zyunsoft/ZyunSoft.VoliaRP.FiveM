using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Accessories.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Backpack.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.BodyArmor.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Bracelet.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Decals.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Ears.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Footwear.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Glasses.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Headwear.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Legs.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Mask.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Torso.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Undershirt.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.UpperBody.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Watch.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Extensions;

/// <summary>Реєструє типізовані підмодулі одягу outfit.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddAccessories()
			.AddBackpack()
			.AddBodyArmor()
			.AddBracelet()
			.AddDecals()
			.AddEars()
			.AddFootwear()
			.AddGlasses()
			.AddHeadwear()
			.AddLegs()
			.AddMask()
			.AddTorso()
			.AddUndershirt()
			.AddUpperBody()
			.AddWatch();
	}
}
