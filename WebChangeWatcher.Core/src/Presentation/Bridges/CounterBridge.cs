// CounterBridge.cs
using Microsoft.Extensions.Logging;
using WebChangeWatcher.Core.src.Domain.Services;

namespace WebChangeWatcher.Core.src.Presentation.Bridges
{
    public class CounterBridge
    {
        private readonly CounterService _counterService;
        private readonly ILogger<CounterBridge> _logger;

        public CounterBridge(CounterService counterService, ILogger<CounterBridge> logger)
        {
            _counterService = counterService;
            _logger = logger;
        }

        public int IncrementCount(int currentCount)
        {
            int nextCount = _counterService.Increment(currentCount);
            _logger.LogInformation("Desktop bridge incremented count to {NextCount}", nextCount);
            return nextCount;
        }
    }
}