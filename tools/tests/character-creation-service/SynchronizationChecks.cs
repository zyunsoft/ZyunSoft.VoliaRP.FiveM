using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.Exceptions;
using System.Text.Json;
using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.UseCases.Apply;
internal static class SynchronizationChecks
{
 internal static async Task RunAsync()
 {
  var handler=new Handler();var sync=new SynchronizationApplyUseCase([handler],new Transaction(),TimeProvider.System);
  using var data=JsonDocument.Parse("{}");
  var entry=new SynchronizationEntry("test:key","test",Guid.NewGuid(),DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),data.RootElement);
  var receipts=await sync.ExecuteAsync([entry]);
  if (handler.Calls!=1 || receipts.Count!=1 || receipts[0].Key!=entry.Key) throw new InvalidOperationException("Generic delivery dispatch failed");
  foreach (var invalid in new IReadOnlyList<SynchronizationEntry>[] { [entry,entry],[entry with { Kind="missing" }],[entry with { ObservedAtUnixMilliseconds=0 }],[entry with { CharacterId=Guid.Empty }] })
  {
   try { await sync.ExecuteAsync(invalid);throw new InvalidOperationException("Invalid batch accepted"); }
   catch (SynchronizationBatchInvalidException) { }
  }
  foreach(double value in new[]{-1d,101d,double.NaN,double.PositiveInfinity})
  {
   try { _=new CharacterVitalState(value,null);throw new InvalidOperationException("Invalid HP accepted"); }
   catch(CharacterHealthInvalidException) { }
  }
  _=new CharacterVitalState(1,new CharacterInjuryState{Version=1,Sequence=0});
  foreach(var injury in new CharacterInjuryState[]{new(){Version=-1},new(){Phase=CharacterInjuryPhase.Knocked},new(){Phase=CharacterInjuryPhase.Healthy,Consciousness=50},new(){LastDamageId=Guid.NewGuid()}})
  {
   try { _=new CharacterVitalState(1,injury);throw new InvalidOperationException("Invalid typed injury state accepted"); }
   catch(CharacterException) { }
  }
  if(handler.Calls!=1)throw new InvalidOperationException("Invalid envelope must not reach feature handlers");
  Console.WriteLine("PASS: generic synchronization dispatch, receipts, envelope validation and health value object");
 }
 private sealed class Handler:ISynchronizationHandler
 {
  public string Kind=>"test"; public int Calls;
  public Task ApplyAsync(IReadOnlyList<SynchronizationEntry> entries,CancellationToken cancellationToken){Calls++;return Task.CompletedTask;}
 }
}
