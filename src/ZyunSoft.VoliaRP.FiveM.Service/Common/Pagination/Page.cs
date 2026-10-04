using System.Collections.ObjectModel;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination;

/// <summary>Сторінка результатів посторінкового запиту.</summary>
public sealed class Page<TItem>
{
	/// <summary>Створює незмінну сторінку записів.</summary>
	public Page(IEnumerable<TItem> items, long? nextCursor)
	{
		ArgumentNullException.ThrowIfNull(items);
		Items = new ReadOnlyCollection<TItem>([.. items]);
		NextCursor = nextCursor;
	}

	/// <summary>Записи поточної сторінки.</summary>
	public IReadOnlyList<TItem> Items { get; }
	/// <summary>Курсор наступної сторінки або <see langword="null"/>, якщо її немає.</summary>
	public long? NextCursor { get; }
}
