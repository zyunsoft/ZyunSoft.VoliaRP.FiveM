using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ApplicationModels;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Conventions.Routes;

/// <summary>
/// Базова конвенція для комбінування маршрутів базового та конкретного контролера.
/// </summary>
internal abstract class ControllerRouteConvention<TBaseController> : IControllerModelConvention
	where TBaseController : ControllerBase
{
	public void Apply(ControllerModel controller)
	{
		if (!typeof(TBaseController).IsAssignableFrom(controller.ControllerType))
		{
			return;
		}

		List<string> baseRoutes = GetRouteTemplatesFromBaseTypes(
			controller.ControllerType,
			typeof(TBaseController));
		if (baseRoutes.Count == 0)
		{
			return;
		}

		if (controller.Selectors.Count == 0)
		{
			controller.Selectors.Add(new SelectorModel
			{
				AttributeRouteModel = new AttributeRouteModel(new RouteAttribute(string.Join('/', baseRoutes)))
			});
			return;
		}

		foreach (SelectorModel selector in controller.Selectors)
		{
			if (selector.AttributeRouteModel is null)
			{
				selector.AttributeRouteModel = new AttributeRouteModel(
					new RouteAttribute(string.Join('/', baseRoutes)));
				continue;
			}

			var template = selector.AttributeRouteModel.Template ?? string.Empty;
			if (selector.AttributeRouteModel.IsAbsoluteTemplate)
			{
				continue;
			}

			var routePrefix = GetRoutePrefix(baseRoutes, template);
			if (!string.IsNullOrWhiteSpace(routePrefix))
			{
				selector.AttributeRouteModel.Template = Combine(routePrefix, template);
			}
		}
	}

	protected static List<string> GetRouteTemplatesFromBaseTypes(
		Type controllerType,
		Type rootControllerType)
	{
		List<string> routes = [];
		for (Type? baseType = controllerType.BaseType;
			baseType is not null && rootControllerType.IsAssignableFrom(baseType);
			baseType = baseType.BaseType)
		{
			foreach (RouteAttribute routeAttribute in baseType
				.GetCustomAttributes(inherit: false)
				.OfType<RouteAttribute>())
			{
				if (!string.IsNullOrWhiteSpace(routeAttribute.Template))
				{
					routes.Add(routeAttribute.Template);
				}
			}
		}

		routes.Reverse();
		return routes;
	}

	private static string? GetRoutePrefix(
		List<string> baseRoutes,
		string template)
	{
		var includedRouteCount = 0;
		for (var routeCount = baseRoutes.Count; routeCount > 0; routeCount--)
		{
			var inheritedRoute = string.Join('/', baseRoutes.Skip(baseRoutes.Count - routeCount));
			if (template.Equals(inheritedRoute, StringComparison.OrdinalIgnoreCase)
				|| template.StartsWith($"{inheritedRoute}/", StringComparison.OrdinalIgnoreCase))
			{
				includedRouteCount = routeCount;
				break;
			}
		}

		return baseRoutes.Count == includedRouteCount
			? null
			: string.Join('/', baseRoutes.Take(baseRoutes.Count - includedRouteCount));
	}

	private static string Combine(string prefix, string suffix)
	{
		return string.IsNullOrWhiteSpace(suffix)
			? prefix
			: $"{prefix.TrimEnd('/')}/{suffix.TrimStart('/')}";
	}
}
