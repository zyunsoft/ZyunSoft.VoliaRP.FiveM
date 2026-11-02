using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory;

public interface IDamageHistoryRepository
{
	Task AppendAsync(IReadOnlyList<DamageEvent> events, CancellationToken cancellationToken);
	Task<IReadOnlyList<DamageEventModel>> SearchAsync(DamageHistoryQuery query, CancellationToken cancellationToken);
}
