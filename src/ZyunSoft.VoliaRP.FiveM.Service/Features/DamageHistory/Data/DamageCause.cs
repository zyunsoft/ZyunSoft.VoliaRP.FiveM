namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

// Permanent wire/storage codes. New reasons append codes; feature-owned reasons use Custom + CauseKey.
public enum DamageCause : short
{
	Unknown = 0,
	Weapon = 1,
	Fall = 2,
	Vehicle = 3,
	Fire = 4,
	Water = 5,
	Explosion = 6,
	Melee = 7,
	Electric = 8,
	Animal = 9,
	Bleeding = 10,
	Exhaustion = 11,
	WaterCannon = 12,
	Gas = 13,
	Impact = 14,
	Extinguisher = 15,
	Sedative = 16,
	VehicleWeapon = 17,
	Custom = 255
}
