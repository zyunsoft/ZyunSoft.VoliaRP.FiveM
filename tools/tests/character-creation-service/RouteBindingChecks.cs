using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Mvc.ApplicationModels;
using Microsoft.AspNetCore.Mvc.Infrastructure;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using Microsoft.Extensions.DependencyInjection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

internal static class RouteBindingChecks
{
    internal static void Run()
    {
        var assembly = typeof(CharacterModel).Assembly;
        var conventionType = assembly.GetType("ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Api.FiveM.FiveMControllerRouteConvention", true)!;
        var convention = (IControllerModelConvention)Activator.CreateInstance(conventionType, true)!;
        var builder = WebApplication.CreateBuilder();
        builder.Services.AddControllers(options => options.Conventions.Add(convention)).AddApplicationPart(assembly);
        using var provider = builder.Services.BuildServiceProvider();
        var allActions = provider.GetRequiredService<IActionDescriptorCollectionProvider>().ActionDescriptors.Items;
        if (allActions.Count(action => action.AttributeRouteInfo?.Template == "api/fivem/server/synchronization") != 1)
            throw new InvalidOperationException("The unified synchronization route must be discovered");
        if(allActions.Count(action=>action.AttributeRouteInfo?.Template=="api/fivem/server/damage-history/search")!=1)throw new InvalidOperationException("Damage history server route is missing");
        if (allActions.Any(action => action.AttributeRouteInfo?.Template == "api/fivem/server/characters/positions")) throw new InvalidOperationException("Legacy position endpoint must be removed");
        foreach (string route in new[] {
            "api/fivem/users/{userId:guid}/settings/{settingName}",
            "api/fivem/users/{userId:guid}/characters/{characterId:guid}/settings/{settingName}"
        })
        {
            var settingAction = allActions.Single(action => action.AttributeRouteInfo?.Template == route);
            foreach (var parameter in settingAction.Parameters.Where(parameter => parameter.Name is "userId" or "characterId" or "settingName"))
                if (parameter.BindingInfo?.BindingSource != BindingSource.Path)
                    throw new InvalidOperationException($"{route}: {parameter.Name} must bind from the path");
        }
        var actions = allActions
            .Where(action => action.AttributeRouteInfo?.Template?.Contains("/creation/", StringComparison.Ordinal) == true).ToArray();
        if (actions.Length != 4) throw new InvalidOperationException("All four creation routes must be discovered");
        foreach (var action in actions)
        {
            foreach (string name in new[] {"userId", "characterId"})
            {
                var parameter = action.Parameters.Single(parameter => parameter.Name == name);
                if (parameter.BindingInfo?.BindingSource != BindingSource.Path)
                    throw new InvalidOperationException($"{action.DisplayName}: {name} binds from {parameter.BindingInfo?.BindingSource?.Id}, not the URL path");
            }
        }
    }
}
