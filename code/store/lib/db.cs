// CS store: thin wrapper over the SQLite that ships with Windows (winsqlite3.dll).
// Loaded in memory with Add-Type -TypeDefinition from Windows PowerShell 5.1. Nothing is compiled to disk
// by us and nothing is installed. Extended from the proof of concept (poc\db.cs):
//   - rows come back as string[][] (customer text may contain '|' and newlines, so no joined strings);
//   - NULL can be bound and read; text is bound with its byte length so embedded NUL characters survive;
//   - transactions, last_insert_rowid, multi-statement scripts for migrations;
//   - errors carry the SQLite result code so the caller can tell "busy" from a real fault.
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public class CsDbException : Exception {
  public int Rc;
  public CsDbException(int rc, string msg) : base(msg) { Rc = rc; }
  public bool IsBusy { get { return Rc == 5 || Rc == 6; } }
}

// A refusal or fault raised by a verb: becomes the "ERR <code> <message>" line and the exit code.
public class CsFail : Exception {
  public string Code; public int ExitCode;
  public CsFail(string code, string msg, int exitCode) : base(msg) { Code = code; ExitCode = exitCode; }
}

public static class CsSq {
  const string Dll = "winsqlite3.dll";
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_open16([MarshalAs(UnmanagedType.LPWStr)] string file, out IntPtr db);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_close_v2(IntPtr db);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_busy_timeout(IntPtr db, int ms);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_prepare16_v2(IntPtr db, [MarshalAs(UnmanagedType.LPWStr)] string sql, int nBytes, out IntPtr stmt, IntPtr tail);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi, EntryPoint = "sqlite3_prepare16_v2")] public static extern int sqlite3_prepare16_v2_ptr(IntPtr db, IntPtr sql, int nBytes, out IntPtr stmt, out IntPtr tail);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_step(IntPtr stmt);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_finalize(IntPtr stmt);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_bind_text16(IntPtr stmt, int i, IntPtr v, int nBytes, IntPtr destr);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_bind_int64(IntPtr stmt, int i, long v);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_bind_null(IntPtr stmt, int i);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_column_count(IntPtr stmt);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_column_type(IntPtr stmt, int i);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern IntPtr sqlite3_column_text16(IntPtr stmt, int i);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_column_bytes16(IntPtr stmt, int i);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern IntPtr sqlite3_errmsg16(IntPtr db);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern int sqlite3_changes(IntPtr db);
  [DllImport(Dll, CallingConvention = CallingConvention.Winapi)] public static extern long sqlite3_last_insert_rowid(IntPtr db);
  public static readonly IntPtr Transient = new IntPtr(-1);
}

public class CsDb : IDisposable {
  IntPtr h; bool inTx;

  // plain = true opens a copy for checking only: no WAL switch, so the copy is not modified.
  public CsDb(string path, bool plain) {
    if (CsSq.sqlite3_open16(path, out h) != 0) { string m = h == IntPtr.Zero ? "open failed" : Err(); Dispose(); throw new CsDbException(14, "open: " + m); }
    CsSq.sqlite3_busy_timeout(h, 8000);
    if (!plain) {
      // Several first-time openers can collide on the switch to WAL; the busy timeout does not cover it.
      for (int i = 0; ; i++) {
        try { Query("PRAGMA journal_mode=WAL", null); break; }
        catch (CsDbException e) { if (!e.IsBusy || i >= 80) { Dispose(); throw; } System.Threading.Thread.Sleep(100); }
      }
      Exec("PRAGMA synchronous=NORMAL", null);
    }
    Exec("PRAGMA busy_timeout=8000", null);
    Exec("PRAGMA foreign_keys=ON", null);
  }

  public string Err() { return Marshal.PtrToStringUni(CsSq.sqlite3_errmsg16(h)); }
  CsDbException Fail(int rc, string where) { return new CsDbException(rc, where + " rc=" + rc + ": " + Err()); }

  IntPtr Prepare(string sql) {
    IntPtr st; int rc = CsSq.sqlite3_prepare16_v2(h, sql, -1, out st, IntPtr.Zero);
    if (rc != 0) throw Fail(rc, "prepare");
    return st;
  }

  // Every value is bound as a parameter. null -> NULL, bool -> 0/1, whole numbers -> integer, the rest -> text.
  void Bind(IntPtr st, object[] args) {
    if (args == null) return;
    for (int i = 0; i < args.Length; i++) {
      object o = args[i]; int rc;
      if (o != null && o.GetType().FullName == "System.Management.Automation.PSObject") o = o.GetType().GetProperty("BaseObject").GetValue(o, null);
      if (o == null || o is DBNull) rc = CsSq.sqlite3_bind_null(st, i + 1);
      else if (o is bool) rc = CsSq.sqlite3_bind_int64(st, i + 1, (bool)o ? 1 : 0);
      else if (o is int) rc = CsSq.sqlite3_bind_int64(st, i + 1, (int)o);
      else if (o is long) rc = CsSq.sqlite3_bind_int64(st, i + 1, (long)o);
      else {
        string s = o.ToString();
        IntPtr mem = Marshal.StringToHGlobalUni(s);   // copies every character, embedded NUL included
        try { rc = CsSq.sqlite3_bind_text16(st, i + 1, mem, s.Length * 2, CsSq.Transient); } finally { Marshal.FreeHGlobal(mem); }
      }
      if (rc != 0) throw Fail(rc, "bind");
    }
  }

  // Runs one statement; returns the rows. A NULL column comes back as null.
  public string[][] Query(string sql, object[] args) {
    IntPtr st = Prepare(sql);
    try {
      Bind(st, args);
      var rows = new List<string[]>(); int rc;
      while ((rc = CsSq.sqlite3_step(st)) == 100) {
        int n = CsSq.sqlite3_column_count(st);
        var r = new string[n];
        for (int c = 0; c < n; c++) {
          if (CsSq.sqlite3_column_type(st, c) == 5) { r[c] = null; continue; }
          IntPtr p = CsSq.sqlite3_column_text16(st, c);
          int bytes = CsSq.sqlite3_column_bytes16(st, c);
          r[c] = p == IntPtr.Zero ? "" : Marshal.PtrToStringUni(p, bytes / 2);
        }
        rows.Add(r);
      }
      if (rc != 101) throw Fail(rc, "step");
      return rows.ToArray();
    } finally { CsSq.sqlite3_finalize(st); }
  }

  // Runs one statement; returns the number of rows it changed.
  public int Exec(string sql, object[] args) {
    IntPtr st = Prepare(sql);
    try {
      Bind(st, args); int rc;
      while ((rc = CsSq.sqlite3_step(st)) == 100) { }
      if (rc != 101) throw Fail(rc, "step");
      return CsSq.sqlite3_changes(h);
    } finally { CsSq.sqlite3_finalize(st); }
  }

  // First column of the first row, or null.
  public string Scalar(string sql, object[] args) {
    string[][] r = Query(sql, args);
    return (r.Length == 0 || r[0].Length == 0) ? null : r[0][0];
  }

  public long LastId() { return CsSq.sqlite3_last_insert_rowid(h); }

  // Several statements separated by ';', no parameters. Used only for the schema migrations.
  public void Script(string sql) {
    IntPtr mem = Marshal.StringToHGlobalUni(sql);
    try {
      IntPtr cur = mem;
      while (Marshal.ReadInt16(cur) != 0) {
        IntPtr st, tail;
        int rc = CsSq.sqlite3_prepare16_v2_ptr(h, cur, -1, out st, out tail);
        if (rc != 0) throw Fail(rc, "prepare(script)");
        if (st != IntPtr.Zero) {
          try { do { rc = CsSq.sqlite3_step(st); } while (rc == 100); if (rc != 101) throw Fail(rc, "step(script)"); }
          finally { CsSq.sqlite3_finalize(st); }
        }
        if (tail == cur) break;
        cur = tail;
      }
    } finally { Marshal.FreeHGlobal(mem); }
  }

  // BEGIN IMMEDIATE takes the write lock up front, so two writers queue instead of deadlocking.
  public void Begin() { Exec("BEGIN IMMEDIATE", null); inTx = true; }
  public void Commit() { Exec("COMMIT", null); inTx = false; }
  public void Rollback() { if (!inTx) return; inTx = false; try { Exec("ROLLBACK", null); } catch (Exception) { } }
  public bool InTransaction { get { return inTx; } }

  public void Dispose() {
    if (h != IntPtr.Zero) { Rollback(); CsSq.sqlite3_close_v2(h); h = IntPtr.Zero; }
  }
}

// Small byte-level helpers kept here so large files are not scanned in script.
public static class CsBytes {
  // Offset of the first line that starts with "- " (a list entry), or -1. The header is everything before it.
  public static int FirstEntryOffset(byte[] d) {
    if (d == null) return -1;
    int start = 0;
    if (d.Length >= 3 && d[0] == 0xEF && d[1] == 0xBB && d[2] == 0xBF) start = 3;
    if (d.Length >= start + 2 && d[start] == 0x2D && d[start + 1] == 0x20) return start;
    for (int i = start; i + 2 < d.Length; i++) if (d[i] == 0x0A && d[i + 1] == 0x2D && d[i + 2] == 0x20) return i + 1;
    return -1;
  }
}
