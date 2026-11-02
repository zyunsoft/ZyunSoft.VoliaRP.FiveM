namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

public enum DamageAttribution : short
{
	Unknown = 0,
	WeaponRequest = 1,
	CurrentDriver = 2,
	RecentDriver = 3,
	ObservedPed = 4,
	Self = 5,
	VehiclePusher = 6
}
public enum DamageConfidence : short
{
	Unknown = 0,
	Server = 1,
	ServerObserved = 2,
	OwnerObserved = 3,
	PreventedLethal = 4,
	ServerCondition = 5
}
public enum DamageResolution : short
{
	None = 0,
	Damage = 1,
	Surrender = 2,
	Timeout = 3,
	FirstAid = 4,
	Administrative = 5
}
