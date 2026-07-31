using CitizenFX.FiveM.Client;
using CitizenFX.FiveM.Shared.Script;

namespace ZyunSoft.VoliaRP.FiveM.Client;

public sealed class VoliaClient : IScript
{
    public void Initialize()
    {
        API.Log.Info("Вітаємо у Volia RP! А він показував пісюн");
        API.SetTimeout(ShowHelloWorldHud, 1000);
    }

    private static void ShowHelloWorldHud()
    {
        Native.SendNuiMessage("{\"action\":\"volia:hud:show\"}");
    }
}
