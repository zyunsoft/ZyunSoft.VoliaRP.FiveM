namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers;

/// <summary>Зовнішнє джерело повернуло відповідь, яку не можна безпечно трактувати як статус тривог.</summary>
internal sealed class AirAlertProviderException(string message, Exception? innerException = null)
	: Exception(message, innerException);
