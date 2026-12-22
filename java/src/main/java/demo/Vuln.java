package demo;

import java.security.MessageDigest;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;

/** INTENTIONALLY VULNERABLE demo code. */
public class Vuln {
    private static final String PASSWORD = "admin123";   // hard-coded credential

    public ResultSet find(String user) throws Exception {
        Connection c = DriverManager.getConnection("jdbc:mysql://localhost/db", "root", PASSWORD);
        Statement s = c.createStatement();
        return s.executeQuery("SELECT * FROM users WHERE name = '" + user + "'");   // SQL injection
    }

    public byte[] hash(String in) throws Exception {
        return MessageDigest.getInstance("MD5").digest(in.getBytes());              // weak hash
    }

    public void run(String cmd) throws Exception {
        Runtime.getRuntime().exec(cmd);                                              // command injection
    }

    public void unused() {
        int x = 1;      // unused variable
    }
}
