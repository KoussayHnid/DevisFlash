using DevisFlash.Api.Data;
using DevisFlash.Api.Models;
using DevisFlash.Api.Services;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using QuestPDF.Infrastructure;
using System.Text;

var builder = WebApplication.CreateBuilder(args);

QuestPDF.Settings.License = LicenseType.Community;
builder.Services.AddControllers();
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlite(builder.Configuration.GetConnectionString("DefaultConnection")
        ?? "Data Source=devisflash.db"));
var jwtKey = builder.Configuration["Jwt:Key"]
    ?? throw new InvalidOperationException("La clé JWT Jwt:Key doit être configurée.");
const string developmentJwtKey = "DevisFlash-Local-MVP-Development-Key-Change-Before-Production-2026";
if (!builder.Environment.IsDevelopment() && jwtKey == developmentJwtKey)
    throw new InvalidOperationException("Configurez une clé JWT privée avant tout déploiement.");
if (Encoding.UTF8.GetByteCount(jwtKey) < 32)
    throw new InvalidOperationException("La clé JWT doit contenir au moins 32 octets.");

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = builder.Configuration["Jwt:Issuer"],
            ValidateAudience = true,
            ValidAudience = builder.Configuration["Jwt:Audience"],
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtKey)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30)
        };
    });
builder.Services.AddAuthorization();
builder.Services.AddScoped<IPasswordHasher<User>, PasswordHasher<User>>();
builder.Services.AddScoped<QuotePdfService>();
builder.Services.AddCors(options => options.AddPolicy("LocalDevelopment", policy =>
    policy.SetIsOriginAllowed(origin =>
        Uri.TryCreate(origin, UriKind.Absolute, out var uri)
        && (uri.Host == "localhost" || uri.Host == "127.0.0.1" || uri.Host == "::1" || uri.Host == "10.0.2.2"))
        .AllowAnyHeader()
        .AllowAnyMethod()));

var app = builder.Build();

using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    await db.Database.EnsureCreatedAsync();
    await AppDbContext.EnsureLegacyUserSchemaAsync(db);
    await AppDbContext.SeedAsync(db);
}

app.UseCors("LocalDevelopment");
app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();
app.Run();
