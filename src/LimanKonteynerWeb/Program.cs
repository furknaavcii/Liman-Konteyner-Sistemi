using LimanKonteynerWeb.Data;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();
builder.Services.AddScoped<DbHelper>();

var app = builder.Build();

// Veritabani bossa (orn. yeni bulut sunucu kurulumunda) tablolari ve verileri otomatik yukler
DbInitializer.VeritabaniHazirla(app.Services, app.Environment.ContentRootPath);

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
}

app.UseRouting();
app.UseAuthorization();

app.MapStaticAssets();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}")
    .WithStaticAssets();

app.Run();
