using System.Globalization;
using System.Resources;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.Exceptions;

internal static class DomainExceptionChecks
{
 internal static void Run()
 {
  DomainException[] errors=[new CharacterHealthInvalidException(),new CharacterInjuryStateInvalidException(),
   new CharacterRecoveryPositionInvalidException(),new CharacterKnockStateInvalidException(),new CharacterRecoveryStateInvalidException(),
   new CharacterSessionInvalidException(),new CharacterSessionConflictException(),new DamageHistoryEventInvalidException(),
   new DamageHistoryEventConflictException(),new DamageHistorySearchInvalidException(),new DamageHistoryStorageInvalidException(),
   new SynchronizationBatchInvalidException()];
  foreach(var error in errors)
  {
   var resources=new ResourceManager(error.ResourceType.FullName!,error.ResourceType.Assembly);
   string uk=resources.GetString(error.MessageKey,CultureInfo.GetCultureInfo("uk"))??throw new InvalidOperationException("Missing Ukrainian domain resource: "+error.MessageKey);
   string en=resources.GetString(error.MessageKey,CultureInfo.GetCultureInfo("en"))??throw new InvalidOperationException("Missing English domain resource: "+error.MessageKey);
   if(uk==en||string.IsNullOrWhiteSpace(error.Code)||error.StatusCode<400)throw new InvalidOperationException("Invalid localized domain error");
  }
  Console.WriteLine("PASS: injury, recovery, session, damage and synchronization domain exceptions have Ukrainian and English resources");
 }
}
