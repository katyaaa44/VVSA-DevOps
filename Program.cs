using MyBlazorApp.Components;
using Microsoft.EntityFrameworkCore;
using MyBlazorApp.DatabaseModel;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents();

// Connection string nie je v kóde ani v Gite.
// Lokálne: dotnet user-secrets set "ConnectionStrings:Whiyes5o" "<connection string>"
// V Azure: App Setting ConnectionStrings__Whiyes5o, ktoré nastaví pipeline z tajnej premennej v Library.
// Bez neho aplikácia beží, iba stránky s transakciami ukážu chybu.
builder.Services.AddDbContextFactory<Whiyes5oContext>(options =>
    options.UseMySQL(builder.Configuration.GetConnectionString("Whiyes5o")
        ?? throw new InvalidOperationException(
            "Chýba connection string 'Whiyes5o'. Lokálne ho nastavte cez dotnet user-secrets, v Azure cez App Setting ConnectionStrings__Whiyes5o.")));

var app = builder.Build();

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error", createScopeForErrors: true);
    // The default HSTS value is 30 days. You may want to change this for production scenarios, see https://aka.ms/aspnetcore-hsts.
    app.UseHsts();
}
app.UseStatusCodePagesWithReExecute("/not-found", createScopeForStatusCodePages: true);
app.UseHttpsRedirection();

app.UseAntiforgery();

app.MapStaticAssets();
app.MapRazorComponents<App>()
    .AddInteractiveServerRenderMode();

app.Run();
