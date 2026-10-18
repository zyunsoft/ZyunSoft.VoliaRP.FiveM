namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Поточна серверна позиція одного персонажа в пакетному збереженні.</summary>
public sealed record CharacterPositionUpdate(Guid CharacterId, CharacterPosition Position, long ObservedAtUnixMilliseconds);
