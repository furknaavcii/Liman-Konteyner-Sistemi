using System.Data;
using Microsoft.Data.SqlClient;

namespace LimanKonteynerWeb.Data;

/// <summary>
/// ADO.NET tabanli SQL Server veritabani erisim sinifi.
/// View, Fonksiyon, Stored Procedure ve parametreli SQL sorgularini calistirir.
/// </summary>
public class DbHelper
{
    private readonly string _connectionString;

    public DbHelper(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("LimanDB")
            ?? throw new InvalidOperationException("LimanDB baglanti cumlesi bulunamadi.");
    }

    public SqlConnection BaglantiAc()
    {
        var conn = new SqlConnection(_connectionString);
        conn.Open();
        return conn;
    }

    // SELECT sorgulari ve View / Tablo Degerli Fonksiyonlar icin DataTable dondurur
    public DataTable SorguCalistir(string sql, params SqlParameter[] parametreler)
    {
        using var conn = BaglantiAc();
        using var cmd = new SqlCommand(sql, conn);
        if (parametreler.Length > 0)
        {
            cmd.Parameters.AddRange(parametreler);
        }

        var dt = new DataTable();
        using var adapter = new SqlDataAdapter(cmd);
        adapter.Fill(dt);
        return dt;
    }

    // Sonuc tablosu donduren Stored Procedure'ler icin (orn: sp_KonteynerGecmisi)
    public DataTable ProsedurTabloGetir(string prosedurAdi, params SqlParameter[] parametreler)
    {
        using var conn = BaglantiAc();
        using var cmd = new SqlCommand(prosedurAdi, conn)
        {
            CommandType = CommandType.StoredProcedure
        };
        if (parametreler.Length > 0)
        {
            cmd.Parameters.AddRange(parametreler);
        }

        var dt = new DataTable();
        using var adapter = new SqlDataAdapter(cmd);
        adapter.Fill(dt);
        return dt;
    }

    // INSERT, UPDATE, DELETE komutlari icin
    public int KomutCalistir(string sql, params SqlParameter[] parametreler)
    {
        using var conn = BaglantiAc();
        using var cmd = new SqlCommand(sql, conn);
        if (parametreler.Length > 0)
        {
            cmd.Parameters.AddRange(parametreler);
        }

        return cmd.ExecuteNonQuery();
    }

    // Islem yapan Stored Procedure'ler icin (sp_GemiYanastir, sp_KonteynerTahliye vb.)
    public void ProsedurCalistir(string prosedurAdi, params SqlParameter[] parametreler)
    {
        using var conn = BaglantiAc();
        using var cmd = new SqlCommand(prosedurAdi, conn)
        {
            CommandType = CommandType.StoredProcedure
        };
        if (parametreler.Length > 0)
        {
            cmd.Parameters.AddRange(parametreler);
        }

        cmd.ExecuteNonQuery();
    }

    // Tek deger donduren sorgular ve skaler fonksiyonlar icin
    public object? TekDegerGetir(string sql, params SqlParameter[] parametreler)
    {
        using var conn = BaglantiAc();
        using var cmd = new SqlCommand(sql, conn);
        if (parametreler.Length > 0)
        {
            cmd.Parameters.AddRange(parametreler);
        }

        return cmd.ExecuteScalar();
    }
}
