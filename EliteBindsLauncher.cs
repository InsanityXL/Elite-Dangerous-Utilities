using System;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

// Runs the embedded EliteBinds script inside this process: no console, no temp files.
static class Launcher
{
    [STAThread]
    static void Main()
    {
        try
        {
            string script;
            using (var r = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("script")))
                script = r.ReadToEnd();

            var sma = Assembly.Load("System.Management.Automation, Version=3.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35");
            var factory = sma.GetType("System.Management.Automation.Runspaces.RunspaceFactory", true);
            var runspaceType = sma.GetType("System.Management.Automation.Runspaces.Runspace", true);
            var psType = sma.GetType("System.Management.Automation.PowerShell", true);

            var runspace = factory.GetMethod("CreateRunspace", Type.EmptyTypes).Invoke(null, null);
            Set(runspaceType, runspace, "ApartmentState", ApartmentState.STA);
            var options = runspaceType.GetProperty("ThreadOptions");
            options.SetValue(runspace, Enum.Parse(options.PropertyType, "UseCurrentThread"), null);
            runspaceType.GetMethod("Open", Type.EmptyTypes).Invoke(runspace, null);

            var ps = psType.GetMethod("Create", Type.EmptyTypes).Invoke(null, null);
            psType.GetProperty("Runspace").SetValue(ps, runspace, null);
            psType.GetMethod("AddScript", new[] { typeof(string) }).Invoke(ps, new object[] { script });
            // There is both Invoke() and Invoke<T>(); pick the non-generic one.
            MethodInfo run = null;
            foreach (var m in psType.GetMethods())
                if (m.Name == "Invoke" && !m.IsGenericMethod && m.GetParameters().Length == 0) run = m;
            run.Invoke(ps, null);
        }
        catch (Exception e)
        {
            while (e.InnerException != null) e = e.InnerException;
            MessageBox.Show(e.Message, "EliteBinds could not run");
        }
    }

    static void Set(Type t, object target, string name, object value)
    {
        t.GetProperty(name).SetValue(target, value, null);
    }
}
