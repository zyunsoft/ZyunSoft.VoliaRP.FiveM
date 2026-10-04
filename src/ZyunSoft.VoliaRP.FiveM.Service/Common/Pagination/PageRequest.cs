
using ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination;

/// <summary>Параметри посторінкового запиту.</summary>
public sealed record PageRequest
{
	private const int DefaultLimit = 25;
	private const int MaximumLimit = 100;

	/// <summary>Створює перевірений запит сторінки каталогу.</summary>
	public PageRequest(int limit = DefaultLimit, long? cursor = null)
	{
		if (limit is < 1 or > MaximumLimit || cursor is <= 0)
		{
			throw new PageRequestInvalidException();
		}

		Limit = limit;
		Cursor = cursor;
	}

	/// <summary>Максимальна кількість записів у сторінці.</summary>
	public int Limit { get; }

	/// <summary>Ідентифікатор останнього запису попередньої сторінки.</summary>
	public long? Cursor { get; }
}
