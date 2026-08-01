using Microsoft.AspNetCore.Localization;
using Microsoft.Extensions.Options;

using Vite.AspNetCore;

using ZyunSoft.VoliaRP.FiveM.Service.Extensions;

WebApplicationBuilder builder = WebApplication.CreateBuilder(args);
_ = builder.Services.AddServiceDependencies(builder.Configuration);
_ = builder.Services.AddRazorPages()
	.AddRazorPagesOptions(options => options.RootDirectory = "/Razor/Pages");
_ = builder.Services.AddViteServices(options => options.Manifest = "manifest.json");

WebApplication app = builder.Build();

IOptions<RequestLocalizationOptions> localizationOptions =
	app.Services.GetRequiredService<IOptions<RequestLocalizationOptions>>();

app.UseRequestLocalization(localizationOptions.Value);
app.UseStaticFiles();

_ = app.MapServiceHealthChecks(app.Environment);
app.MapRazorPages();

app.Run();
