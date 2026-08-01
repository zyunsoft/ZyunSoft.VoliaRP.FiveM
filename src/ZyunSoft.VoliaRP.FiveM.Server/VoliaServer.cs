using CitizenFX.FiveM.Server;
using CitizenFX.FiveM.Shared.Script;


namespace ZyunSoft.VoliaRP.FiveM.Server;

public sealed class VoliaServer : IScript
{
	public void Initialize()
	{
		API.Log.Info("Вітаємо у Volia RP!");
	}

	[OnEvent("volia:auth:identity-event")]
	public static void ReceiveIdentityEvent(string eventType, string deliveryId, string attempt, string body)
	{
		API.Log.Info($"Отримано подію Identity: type={eventType}, deliveryId={deliveryId}, attempt={attempt}, body={body}");
	}

	[OnEvent("volia:auth:identity-complete")]
	public static void ReceiveIdentityCompletion(string flowId, string state, bool cancelled)
	{
		API.Log.Info($"Отримано завершення авторизації: flowId={flowId}, state={state}, cancelled={cancelled}");
	}
}
