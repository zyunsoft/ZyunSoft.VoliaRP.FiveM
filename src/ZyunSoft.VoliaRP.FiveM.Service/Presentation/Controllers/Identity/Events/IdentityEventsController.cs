using System.Text.Json;

using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

using ZyunSoft.Identity.ApiClient.Contracts.Constants;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.AuthFlow;
using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.IdentityEvents;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.IdentityEvents;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Identity.Events;

/// <summary>
/// Приймає захищені delivery-події від ZyunSoft Identity.
/// </summary>
[ApiController]
[Route("identity/events/{accessToken}")]
[Authorize(AuthenticationSchemes = IdentityEventsAuthenticationDefaults.SchemeName)]
public sealed class IdentityEventsController(
	ILogger<IdentityEventsController> logger,
	DispatchIdentitySessionTerminatedWorkflow dispatchSessionTerminatedWorkflow,
	DispatchIdentityEventWorkflow dispatchIdentityEventWorkflow,
	ProcessAuthorizationFlowEventWorkflow processAuthorizationFlowEventWorkflow,
	JsonPayloadDeserializer payloadDeserializer) : ControllerBase
{
	private static readonly Action<ILogger, string, Guid, int, Exception?> EventReceivedLog =
		LoggerMessage.Define<string, Guid, int>(
			LogLevel.Information,
			new EventId(1, nameof(EventReceivedLog)),
			"Отримано подію Identity {EventType}, delivery {DeliveryId}, спроба {Attempt}.");

	[HttpPost]
	public async Task<IActionResult> Receive(
		[FromHeader(Name = ProjectDeliveryHeaderNames.EventType)] string? eventType,
		[FromHeader(Name = ProjectDeliveryHeaderNames.DeliveryId)] string? deliveryId,
		[FromHeader(Name = ProjectDeliveryHeaderNames.Attempt)] string? attempt,
		[FromBody] JsonElement payload)
	{
		if (string.IsNullOrWhiteSpace(eventType))
		{
			return BadRequest("Тип події Identity є обов'язковим.");
		}

		if (!Guid.TryParse(deliveryId, out Guid parsedDeliveryId) || parsedDeliveryId == Guid.Empty)
		{
			return BadRequest("Некоректний delivery id події Identity.");
		}

		if (!int.TryParse(attempt, out var parsedAttempt) || parsedAttempt < 1)
		{
			return BadRequest("Некоректний номер спроби доставки події Identity.");
		}

		if (payload.ValueKind is JsonValueKind.Undefined or JsonValueKind.Null)
		{
			return BadRequest("Подія Identity не містить payload.");
		}

		EventReceivedLog(logger, eventType, parsedDeliveryId, parsedAttempt, null);

		switch (eventType)
		{
			case ProjectDeliveryEventTypes.AuthFlowConfirmed:
				{
					var isDeserialized = payloadDeserializer.TryDeserialize(payload, out AuthFlowDeliveryDto? delivery);
					if (!isDeserialized || delivery is null ||
						delivery.DeliveryId != parsedDeliveryId ||
						string.IsNullOrWhiteSpace(delivery.State))
					{
						return BadRequest("Payload підтвердження authorization flow має некоректні дані.");
					}

					await processAuthorizationFlowEventWorkflow.ProcessConfirmedAsync(
						delivery,
						HttpContext.RequestAborted);
					break;
				}
			case ProjectDeliveryEventTypes.AuthFlowCancelled:
			case ProjectDeliveryEventTypes.AuthFlowExpired:
				{
					var isDeserialized = payloadDeserializer.TryDeserialize(payload, out AuthFlowLifecycleDeliveryDto? delivery);
					if (!isDeserialized || delivery is null || delivery.DeliveryId != parsedDeliveryId)
					{
						return BadRequest("Payload authorization flow має некоректні дані.");
					}

					if (eventType == ProjectDeliveryEventTypes.AuthFlowCancelled)
					{
						await processAuthorizationFlowEventWorkflow.ProcessCancelledAsync(
							delivery,
							HttpContext.RequestAborted);
					}
					else
					{
						await processAuthorizationFlowEventWorkflow.ProcessExpiredAsync(
							delivery,
							HttpContext.RequestAborted);
					}

					break;
				}
			case ProjectDeliveryEventTypes.SessionTerminated:
				{
					var isDeserialized = payloadDeserializer.TryDeserialize(payload, out SessionTerminatedDeliveryDto? delivery);

					if (!isDeserialized || delivery is null ||
						delivery.DeliveryId != parsedDeliveryId ||
						delivery.SessionId == Guid.Empty)
					{
						return BadRequest("Payload завершення сесії Identity має некоректні дані.");
					}

					await dispatchSessionTerminatedWorkflow.ExecuteAsync(
						delivery,
						HttpContext.RequestAborted);
					break;
				}
			default:
				{
					await dispatchIdentityEventWorkflow.ExecuteAsync(
						eventType,
						parsedDeliveryId,
						parsedAttempt,
						payload,
						HttpContext.RequestAborted);
					break;
				}
		}

		return Accepted();
	}
}
