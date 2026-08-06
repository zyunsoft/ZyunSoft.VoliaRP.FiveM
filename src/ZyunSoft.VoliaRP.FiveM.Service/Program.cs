using ZyunSoft.VoliaRP.FiveM.Service.Extensions;

WebApplicationBuilder builder = WebApplication.CreateBuilder(new WebApplicationOptions
{
	Args = args,
	WebRootPath = "Presentation/Razor/wwwroot"
});
_ = builder.Services.AddServiceDependencies(builder.Configuration);

WebApplication app = builder.Build();

_ = app.ConfigureServiceApplication();

app.Run();
