// MainPage.xaml.cs
using WebChangeWatcher.Core.src.Presentation.Bridges;

namespace WebChangeWatcher.Desktop.src.app
{
    public partial class MainPage : ContentPage
    {
        public MainPage(CounterBridge counterBridge)
        {
            InitializeComponent();
            WebAppView.SetInvokeJavaScriptTarget(counterBridge);
        }
    }
}

