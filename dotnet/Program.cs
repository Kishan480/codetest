// INTENTIONALLY VULNERABLE demo code.
using System;
using System.Data.SqlClient;
using System.Security.Cryptography;
using System.Text;

class Program
{
    const string ConnectionString = "Server=db;Database=app;User Id=sa;Password=P@ssw0rd123;";

    static void Main(string[] args)
    {
        var name = args.Length > 0 ? args[0] : "";
        using var conn = new SqlConnection(ConnectionString);
        var cmd = new SqlCommand("SELECT * FROM Users WHERE Name = '" + name + "'", conn); // SQL injection
        conn.Open();
        cmd.ExecuteReader();

        using var md5 = MD5.Create();                                                         // weak hash
        Console.WriteLine(Convert.ToHexString(md5.ComputeHash(Encoding.UTF8.GetBytes(name))));
    }
}
