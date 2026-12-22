// CounterService.cs
namespace WebChangeWatcher.Core.src.Domain.Services
{
    public class CounterService
    {
        public int Increment(int currentCount)
        {
            return currentCount + 1;
        }
    }

}

