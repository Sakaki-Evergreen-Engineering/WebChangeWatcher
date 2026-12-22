// IncrementCountFromButtonClick.tsx
async function IncrementCountFromButtonClick(currentCount: number): Promise<number>
{
    if (window.HybridWebView !== undefined)
    {
        return window.HybridWebView.InvokeDotNet<number>('IncrementCount', [currentCount])
    }

    const response: Response = await fetch('/api/counter/increment', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ currentCount: currentCount }) })

    if (!response.ok)
    {
        throw new Error(`Counter API failed with status ${response.status}`)
    }

    const nextCount: number = await response.json()
    return nextCount
}

export
{
    IncrementCountFromButtonClick
}