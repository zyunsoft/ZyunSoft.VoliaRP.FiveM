using System.ComponentModel.DataAnnotations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Poll.Presentation;

/// <summary>
/// Параметри API-запиту на отримання подій.
/// </summary>
public sealed class EventPollRequest
{
	[Range(1, 100)]
	public int Take { get; init; } = 50;

	[Range(1, 300)]
	public int LeaseSeconds { get; init; } = 30;
}
