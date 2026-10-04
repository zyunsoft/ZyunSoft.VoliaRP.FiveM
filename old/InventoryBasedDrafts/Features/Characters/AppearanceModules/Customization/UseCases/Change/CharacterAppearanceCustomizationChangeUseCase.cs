using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.UseCases.Change;

/// <summary>
/// Змінює параметри пластики та незмінних рис зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceCustomizationChangeUseCase(
	ICharacterAppearanceCustomizationRepository customizationRepository,
	IUnitOfWork unitOfWork,
	TimeProvider timeProvider)
{
	/// <summary>
	/// Зберігає нові параметри зовнішності.
	/// </summary>
	public Task ExecuteAsync(
		CharacterAppearanceCustomizationChangeParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			CharacterAppearanceCustomization customization = await customizationRepository.FindAsync(
				parameters.CharacterId,
				transactionCancellationToken)
				?? throw new CharacterAppearanceCustomizationNotFoundException();
			await customizationRepository.SaveAsync(
				customization.ChangeSettings(parameters.Settings, timeProvider.GetUtcNow()),
				transactionCancellationToken);
		}, cancellationToken);
	}
}
