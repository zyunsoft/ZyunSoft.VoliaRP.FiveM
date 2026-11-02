using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Search;

public sealed class DamageHistorySearchUseCase(IDamageHistoryRepository repository)
{
	public Task<IReadOnlyList<DamageEventModel>> ExecuteAsync(DamageHistoryQuery query, CancellationToken cancellationToken = default)
	{
		if (query.From <= 0 || query.Until < query.From || query.Until - query.From > 7L * 24 * 60 * 60 * 1000 || query.Limit is < 1 or > 4096 || query.Offset is < 0 or > 100000
		 || query.VictimId == Guid.Empty || query.AttackerId == Guid.Empty || query.PlayerId is <= 0 || query.SessionId?.Length > 128
		 || (query.CurrentLifeOnly && query.VictimId is null)
		 || (query.Kind is { } kind && !Enum.IsDefined(kind)) || query.Dimension is < 0
		 || (query.Radius is null) != (query.X is null) || (query.X is null) != (query.Y is null) || (query.X is null) != (query.Z is null)
		 || (query.X is { } x && (!float.IsFinite(x) || Math.Abs(x) > 20000)) || (query.Y is { } y && (!float.IsFinite(y) || Math.Abs(y) > 20000))
		 || (query.Z is { } z && (!float.IsFinite(z) || Math.Abs(z) > 3000)) || (query.Radius is { } r && (!float.IsFinite(r) || r <= 0 || r > 2000)))
		{
			throw new DamageHistorySearchInvalidException();
		}

		return repository.SearchAsync(query, cancellationToken);
	}
}
