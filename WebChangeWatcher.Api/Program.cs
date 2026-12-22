// Program.cs
using WebChangeWatcher.Api.src.Presentation.Endpoints;
using WebChangeWatcher.Core.src.Domain.Services;

namespace WebChangeWatcher.Api
{
    public static class Program
    {
        public static async Task Main(string[] args)
        {
            WebApplicationBuilder builder = WebApplication.CreateBuilder(args);
            builder.Services.AddSingleton<CounterService>();

            WebApplication app = builder.Build();
            app.MapCounterEndpoints();

            await app.RunAsync();
        }
    }
}