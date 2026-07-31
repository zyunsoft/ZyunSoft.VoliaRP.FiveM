using CitizenFX.FiveM.Server;
using CitizenFX.FiveM.Shared.Script;

namespace ZyunSoft.VoliaRP.FiveM.Server;

public sealed class VoliaServer : IScript
{
    public void Initialize()
    {
        API.Log.Info("Вітаємо у Volia RP!");
    }
}
