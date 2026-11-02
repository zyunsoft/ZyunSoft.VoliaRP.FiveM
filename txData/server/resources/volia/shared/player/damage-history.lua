-- Permanent storage/wire codes. New built-in values append; feature causes use 255 + their stable key.
Volia.Player.DamageHistoryCodes = {
 kind={damage=1,knock=2,consciousness=3,recovery=4},
 cause={unknown=0,weapon=1,fall=2,vehicle=3,fire=4,water=5,explosion=6,melee=7,electric=8,animal=9,bleeding=10,exhaustion=11,water_cannon=12,gas=13,impact=14,extinguisher=15,sedative=16,vehicle_weapon=17},
 attribution={unknown=0,['weapon-request']=1,['current-driver']=2,['recent-driver']=3,['owner-observed-ped']=4,self=5,['vehicle-pusher']=6},
 confidence={unknown=0,server=1,['server-observed']=2,['owner-observed']=3,['prevented-lethal-request']=4,['server-condition']=5},
 resolution={damage=1,surrender=2,timeout=3,firstAid=4,administrative=5},
}
