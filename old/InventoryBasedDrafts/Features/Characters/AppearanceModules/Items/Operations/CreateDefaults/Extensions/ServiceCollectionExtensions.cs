using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.CreateDefaults;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.Equip;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.CreateDefaults.Extensions;

/// <summary>
/// Реєструє створення початкових предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreateDefaults(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped(static serviceProvider => new CharacterAppearanceItemCreateDefaultsOperation(
			serviceProvider.GetRequiredService<CharacterAppearanceItemEquipmentPolicy>(),
			serviceProvider.GetRequiredService<CharacterAppearanceItemCreateOperation>(),
			serviceProvider.GetRequiredService<CharacterAppearanceItemEquipOperation>(),
			serviceProvider.GetRequiredService<IUnitOfWork>()));
	}
}
