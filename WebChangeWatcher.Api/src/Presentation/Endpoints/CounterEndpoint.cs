// CounterEndpoint.cs
using Microsoft.AspNetCore.Http.HttpResults;
using WebChangeWatcher.Core.src.Domain.Services;

namespace WebChangeWatcher.Api.src.Presentation.Endpoints
{
    public static class CounterEndpoint
    {
        public sealed record CounterRequest(int CurrentCount);

        public static void MapCounterEndpoints(this IEndpointRouteBuilder endpoints)
        {
            endpoints.MapPost("/api/counter/increment", IncrementCount);
        }

        private static Ok<int> IncrementCount(CounterRequest counterRequest, CounterService counterService, ILogger<CounterService> logger)
        {
            int nextCount = counterService.Increment(counterRequest.CurrentCount);
            logger.LogInformation("API incremented count to {NextCount}", nextCount);
            return TypedResults.Ok(nextCount);
        }
    }
}



