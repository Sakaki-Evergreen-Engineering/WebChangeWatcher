// MauiProgram.cs
using Microsoft.Extensions.Logging;
using WebChangeWatcher.Core.src.Domain.Services;
using WebChangeWatcher.Core.src.Presentation.Bridges;

namespace WebChangeWatcher.Desktop.src.app
{
	public static class MauiProgram
	{
		public static MauiApp CreateMauiApp()
		{
			MauiAppBuilder builder = MauiApp.CreateBuilder();
			builder
				.UseMauiApp<App>()
				.ConfigureFonts(fonts =>
				{
					fonts.AddFont("OpenSans-Regular.ttf", "OpenSansRegular");
					fonts.AddFont("OpenSans-Semibold.ttf", "OpenSansSemibold");
				});


			builder.Services.AddSingleton<CounterService>();
			builder.Services.AddSingleton<CounterBridge>();
			builder.Services.AddTransient<MainPage>();

#if DEBUG
			builder.Logging.AddDebug();
			builder.Services.AddHybridWebViewDeveloperTools();
#endif

			return builder.Build();
		}
	}



}


