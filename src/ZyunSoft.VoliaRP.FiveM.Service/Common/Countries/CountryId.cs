using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Countries;

/// <summary>
/// Типізований ідентифікатор країни в базі даних.
/// </summary>
public readonly record struct CountryId
{
	public CountryId(long value)
	{
		if (value <= 0)
		{
			throw new CountryIdInvalidException();
		}

		Value = value;
	}

	public long Value { get; }

	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
