using System.Text.Json;
using System.Reflection;
using Dapper;
using Npgsql;
using Microsoft.Extensions.Logging.Abstractions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Search;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Apply;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;
internal static class DamageHistoryChecks
{
 internal static async Task RunAsync(NpgsqlDataSource? source=null)
 {
  long now=DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();Guid victim=Guid.NewGuid(),attacker=Guid.NewGuid(),id=Guid.NewGuid();
  object?[] values=[id,1,now,1,3,null,17,2,4294967295L,31086,3,2,1,"session-victim",attacker,2,"session-driver",0,10,20,30,11,20,30,4294967295L,32,"Автомобіль",null,0,null,null];
  JsonElement Data(object?[] v)=>JsonSerializer.SerializeToElement(new {v=1,e=v});
  DamageEvent item=DamageEventCodec.Decode(victim,Data(values));
  object?[] pushed=[..values];pushed[10]=6;
  if(DamageEventCodec.Decode(victim,Data(pushed)).Attribution!=DamageAttribution.VehiclePusher)throw new InvalidOperationException("Pusher attribution was lost");
  if(item.AttackerId!=attacker||item.WeaponHash!=uint.MaxValue||item.VehicleModel!=uint.MaxValue||item.Attribution!=DamageAttribution.RecentDriver)throw new InvalidOperationException("Compact damage evidence lost fields");
  foreach((int index,object? invalid)in new (int,object?)[]{(0,Guid.Empty),(4,18),(6,-1),(8,4294967296L),(9,65536),(18,double.MaxValue),(23,null),(15,null),(3,0)})
  {
   object?[] copy=[..values];copy[index]=invalid;
   try{_ = DamageEventCodec.Decode(victim,Data(copy));throw new InvalidOperationException("Invalid damage accepted");}catch(DamageHistoryEventInvalidException){}
  }
  object?[] custom=[..values];custom[4]=255;custom[5]="survival.hunger";
  if(DamageEventCodec.Decode(victim,Data(custom)).CauseKey!="survival.hunger")throw new InvalidOperationException("Feature cause was lost");
  var fake=new Repository();var search=new DamageHistorySearchUseCase(fake);
  await search.ExecuteAsync(new(){VictimId=victim,From=now-1000,Until=now,Limit=64});
  foreach(var query in new DamageHistoryQuery[]{new(){From=now,Until=now-1},new(){From=1,Until=now},new(){From=now-1,Until=now,Limit=4097},new(){From=now-1,Until=now,X=1},new(){From=now-1,Until=now,CurrentLifeOnly=true}})
  {try{await search.ExecuteAsync(query);throw new InvalidOperationException("Unbounded damage search accepted");}catch(DamageHistorySearchInvalidException){}}
  if(fake.Searches!=1)throw new InvalidOperationException("Invalid search reached storage");
  if(source is null){Console.WriteLine("PASS: compact damage codec, numeric causes, custom conditions, unsigned hashes and bounded search");return;}
  var tx=new PostgreSqlTransaction(source,NullLogger<PostgreSqlTransaction>.Instance);
  var repo=(IDamageHistoryRepository)Activator.CreateInstance(typeof(IDamageHistoryRepository).Assembly.GetType("ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Persistence.DamageHistoryPersistence",true)!,[source,tx])!;
  var handler=(ISynchronizationHandler)Activator.CreateInstance(typeof(IDamageHistoryRepository).Assembly.GetType("ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Synchronization.DamageHistorySynchronizationHandler",true)!,[repo])!;
  var sync=new SynchronizationApplyUseCase([handler],tx,TimeProvider.System);
  var entry=new SynchronizationEntry($"character.damage:{id}","character.damage",victim,now,Data(values));
  await sync.ExecuteAsync([entry]);await sync.ExecuteAsync([entry]);
  var queryGood=new DamageHistoryQuery{VictimId=victim,From=now-1000,Until=now+1000,Dimension=0,X=10,Y=20,Z=30,Radius=1};
  var found=await new DamageHistorySearchUseCase(repo).ExecuteAsync(queryGood);
  if(found.Count!=1||found[0].Event.Id!=id||found[0].Attacker?.PublicId!=2||found[0].Event.AttackerSession!="session-driver")throw new InvalidOperationException("Damage query or deduplication failed");
  if((await repo.SearchAsync(queryGood with{AttackerId=Guid.NewGuid()},default)).Count!=0)throw new InvalidOperationException("Attacker filter ignored");
  object?[] other=[..values];other[6]=18;
  try{await sync.ExecuteAsync([entry with{Data=Data(other)}]);throw new InvalidOperationException("Conflicting event overwritten");}catch(DamageHistoryEventConflictException){}
  if((await repo.SearchAsync(queryGood,default)).Single().Event.HealthDelta!=17)throw new InvalidOperationException("Conflict did not roll back");
  var secondAttacker=Guid.NewGuid();object?[] combined=[..values];combined[0]=Guid.NewGuid();combined[14]=null;combined[15]=null;combined[16]=null;
  combined[30]=new DamageContributor[]{new(attacker,2,"session-driver",1,now,1,2,3),new(secondAttacker,3,"session-other",1,now,2,3,4)};
  var combinedId=(Guid)combined[0]!;
  await sync.ExecuteAsync([new SynchronizationEntry($"character.damage:{combinedId}","character.damage",victim,now,Data(combined))]);
  var combinedRows=await repo.SearchAsync(queryGood with{AttackerId=secondAttacker},default);
  if(combinedRows.Count!=1||combinedRows[0].Event.AttackerId is not null||combinedRows[0].Event.Contributors?.Length!=2)throw new InvalidOperationException("Ambiguous sources were lost or attributed to one attacker");
  var reset=DamageEventCodec.Decode(victim,Data(values)) with{Id=Guid.NewGuid(),Kind=DamageEventKind.ConsciousnessLost,At=now+1};
  var latest=DamageEventCodec.Decode(victim,Data(pushed)) with{Id=Guid.NewGuid(),At=now+2};
  await repo.AppendAsync([reset,latest],default);
  var current=await repo.SearchAsync(queryGood with{CurrentLifeOnly=true,Kind=DamageEventKind.Damage},default);
  if(current.Count!=1||current[0].Event.Id!=latest.Id||current[0].Event.Attribution!=DamageAttribution.VehiclePusher)throw new InvalidOperationException("Current-life history contains a previous episode or lost the pusher");
  if((await repo.SearchAsync(queryGood with{Kind=DamageEventKind.Damage},default)).Count!=3)throw new InvalidOperationException("Current-life filter erased the investigation archive");
  Console.WriteLine("PASS: real PostgreSQL batch, exact replay, immutable conflict, session attribution, spatial/time filters and unsigned vehicle/weapon hashes");
 }
 private sealed class Repository:IDamageHistoryRepository
 {
  public int Searches;
  public Task AppendAsync(IReadOnlyList<DamageEvent> events,CancellationToken cancellationToken)=>Task.CompletedTask;
  public Task<IReadOnlyList<DamageEventModel>> SearchAsync(DamageHistoryQuery query,CancellationToken cancellationToken){Searches++;return Task.FromResult<IReadOnlyList<DamageEventModel>>([]);}
 }
}
