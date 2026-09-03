using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;

/// <summary>
/// Внутрішній ідентифікатор користувача.
/// </summary>
public sealed record UserId
{
	/// <summary>
	/// Створює ідентифікатор користувача.
	/// </summary>
	/// <param name="value">Числове значення ідентифікатора.</param>
	public UserId(long value)
	{
		if (value < 0)
		{
			throw new UserIdNegativeException();
		}

		Value = value;
	}

	/// <summary>
	/// Числове значення ідентифікатора.
	/// </summary>
	public long Value { get; }

	/// <summary>
	/// Визначає, чи ідентифікатор ще не призначений сховищем.
	/// </summary>
	public bool IsNew => Value == 0;

	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
