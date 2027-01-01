import type * as $deno from "$/amber/amber.mjs";
import * as $build from "$/amber/amber/build.mjs";
import { toCaaRecord } from "~/amber/caa_record.ts";
import { toConnectOptions } from "~/amber/connect_option.ts";
import { toConnectTlsOptions } from "~/amber/connect_tls_option.ts";
import { toListenOptions } from "~/amber/listen_option.ts";
import { toListenTlsOptions } from "~/amber/listen_tls_option.ts";
import { toMxRecord } from "~/amber/mx_record.ts";
import { toNaptrRecord } from "~/amber/naptr_record.ts";
import { toRecordType } from "~/amber/record_type.ts";
import { toResolveDnsOptionsArray } from "~/amber/resolve_dns_option.ts";
import { toSoaRecord } from "~/amber/soa_record.ts";
import { toSrvRecord } from "~/amber/srv_record.ts";
import { toStartTlsOptions } from "~/amber/start_tls_option.ts";
import { upgradeWebSocket } from "~/amber/web_socket_upgrade.ts";
import * as $dirEntry from "$/amber/amber/dir_entry.mjs";
import * as $makeTemp from "$/amber/amber/make_temp.mjs";
import * as $mkdir from "$/amber/amber/mkdir.mjs";
import * as $open from "$/amber/amber/open.mjs";
import * as $remove from "$/amber/amber/remove.mjs";
import * as $symlink from "$/amber/amber/symlink.mjs";
import * as $version from "$/amber/amber/version.mjs";
import * as $watchFs from "$/amber/amber/watch_fs.mjs";
import * as $writeFile from "$/amber/amber/write_file.mjs";
import { unwrap } from "$/gleam_stdlib/gleam/option.mjs";
import { seconds } from "$/gleam_time/gleam/time/duration.mjs";
import { toArchType } from "~/amber/build/arch.ts";
import { toOsType } from "~/amber/build/os.ts";
import { fromPromise, fromThrows } from "~/amber/error.ts";
import { toGleamFileInfo } from "~/amber/file_info.ts";
import { toMemoryUsageType } from "~/amber/memory_usage.ts";
import { toConsoleSizeType } from "~/amber/console_size.ts";
import { toInspectOptions } from "~/amber/inspect_option.ts";
import { toNetworkInterfaceInfoType } from "~/amber/network_interface_info.ts";
import { toSignal } from "~/amber/signal.ts";
import { toSystemMemoryInfoType } from "~/amber/system_memory_info.ts";
import { fromBitArray, toBitArray } from "~/utils/bit_array.ts";
import { fromArray, fromArrayMapped, toArray } from "~/utils/list.ts";
import { toOption } from "~/utils/option.ts";
import { fromTimestamp } from "~/utils/time.ts";

// File System

export const link_sync: typeof $deno.link_sync = (oldpath, newpath) => {
  return fromThrows(() => Deno.linkSync(oldpath, newpath));
};

function toOpenOptions(options: $open.OpenOption$[]): Deno.OpenOptions {
  const result: Deno.OpenOptions = {};
  for (const option of options) {
    if ($open.OpenOption$isAppend(option)) result.append = true;
    else if ($open.OpenOption$isCreate(option)) result.create = true;
    else if ($open.OpenOption$isCreateNew(option)) result.createNew = true;
    else if ($open.OpenOption$isMode(option)) {
      result.mode = $open.OpenOption$Mode$0(option);
    } else if ($open.OpenOption$isRead(option)) result.read = true;
    else if ($open.OpenOption$isTruncate(option)) result.truncate = true;
    else if ($open.OpenOption$isWrite(option)) result.write = true;
  }
  return result;
}

export const open_sync: typeof $deno.open_sync = (path) => {
  return fromThrows(() => Deno.openSync(path));
};

export const open_sync_with: typeof $deno.open_sync_with = (path, options) => {
  return fromThrows(() => Deno.openSync(path, toOpenOptions(toArray(options))));
};

export const create_sync: typeof $deno.create_sync = (path) =>
  fromThrows(() => Deno.createSync(path));

function toMkdirOptions(options: $mkdir.MkdirOption$[]): Deno.MkdirOptions {
  const result: Deno.MkdirOptions = {};
  for (const option of options) {
    if ($mkdir.MkdirOption$isMode(option)) {
      result.mode = $mkdir.MkdirOption$Mode$0(option);
    } else if ($mkdir.MkdirOption$isRecursive(option)) result.recursive = true;
  }
  return result;
}

export const mkdir_sync: typeof $deno.mkdir_sync = (path) => {
  return fromThrows(() => {
    Deno.mkdirSync(path);
  });
};

export const mkdir_sync_with: typeof $deno.mkdir_sync_with = (
  path,
  options,
) => {
  return fromThrows(() => {
    Deno.mkdirSync(path, toMkdirOptions(toArray(options)));
  });
};

function toMakeTempOptions(
  options: $makeTemp.MakeTempOption$[],
): Deno.MakeTempOptions {
  const result: Deno.MakeTempOptions = {};
  for (const option of options) {
    if ($makeTemp.MakeTempOption$isDir(option)) {
      result.dir = $makeTemp.MakeTempOption$Dir$0(option);
    } else if ($makeTemp.MakeTempOption$isPrefix(option)) {
      result.prefix = $makeTemp.MakeTempOption$Prefix$0(option);
    } else if ($makeTemp.MakeTempOption$isSuffix(option)) {
      result.suffix = $makeTemp.MakeTempOption$Suffix$0(option);
    }
  }
  return result;
}

export const make_temp_dir_sync: typeof $deno.make_temp_dir_sync = () => {
  return fromThrows(() => Deno.makeTempDirSync());
};

export const make_temp_dir_sync_with: typeof $deno.make_temp_dir_sync_with = (
  options,
) => {
  return fromThrows(() =>
    Deno.makeTempDirSync(toMakeTempOptions(toArray(options)))
  );
};

export const make_temp_file_sync: typeof $deno.make_temp_file_sync = () => {
  return fromThrows(() => Deno.makeTempFileSync());
};

export const make_temp_file_sync_with: typeof $deno.make_temp_file_sync_with = (
  options,
) => {
  return fromThrows(() =>
    Deno.makeTempFileSync(toMakeTempOptions(toArray(options)))
  );
};

export const chmod_sync: typeof $deno.chmod_sync = (path, mode) => {
  return fromThrows(() => {
    Deno.chmodSync(path, mode);
  });
};

export const chown_sync: typeof $deno.chown_sync = (path, uid, gid) => {
  return fromThrows(() => {
    Deno.chownSync(path, unwrap(uid, null), unwrap(gid, null));
  });
};

function toRemoveOptions(
  options: $remove.RemoveOption$[],
): Deno.RemoveOptions {
  const result: Deno.RemoveOptions = {};
  for (const option of options) {
    if ($remove.RemoveOption$isRecursive(option)) result.recursive = true;
  }
  return result;
}

export const remove_sync: typeof $deno.remove_sync = (path) => {
  return fromThrows(() => {
    Deno.removeSync(path);
  });
};

export const remove_sync_with: typeof $deno.remove_sync_with = (
  path,
  options,
) => {
  return fromThrows(() => {
    Deno.removeSync(path, toRemoveOptions(toArray(options)));
  });
};

export const rename_sync: typeof $deno.rename_sync = (oldpath, newpath) => {
  return fromThrows(() => {
    Deno.renameSync(oldpath, newpath);
  });
};

export const read_text_file_sync: typeof $deno.read_text_file_sync = (path) => {
  return fromThrows(() => Deno.readTextFileSync(path));
};

export const read_file_sync: typeof $deno.read_file_sync = (path) => {
  return fromThrows(() => toBitArray(Deno.readFileSync(path)));
};

export const real_path_sync: typeof $deno.real_path_sync = (path) => {
  return fromThrows(() => Deno.realPathSync(path));
};

export const read_dir_sync: typeof $deno.read_dir_sync = (path) => {
  return fromThrows(() => {
    const entries = Deno.readDirSync(path);
    return fromArrayMapped(
      Array.from(entries),
      (entry) =>
        $dirEntry.DirEntry$DirEntry(
          entry.name,
          entry.isFile,
          entry.isDirectory,
          entry.isSymlink,
        ),
    );
  });
};

export const copy_file_sync: typeof $deno.copy_file_sync = (
  from_path,
  to_path,
) => {
  return fromThrows(() => {
    Deno.copyFileSync(from_path, to_path);
  });
};

export const read_link_sync: typeof $deno.read_link_sync = (path) => {
  return fromThrows(() => Deno.readLinkSync(path));
};

export const lstat_sync: typeof $deno.lstat_sync = (path) => {
  return fromThrows(() => toGleamFileInfo(Deno.lstatSync(path)));
};

export const stat_sync: typeof $deno.stat_sync = (path) => {
  return fromThrows(() => toGleamFileInfo(Deno.statSync(path)));
};

function toWriteFileOptions(
  options: $writeFile.WriteFileOption$[],
): Deno.WriteFileOptions {
  const result: Deno.WriteFileOptions = {};
  for (const option of options) {
    if ($writeFile.WriteFileOption$isAppend(option)) result.append = true;
    else if ($writeFile.WriteFileOption$isCreate(option)) {
      result.create = $writeFile.WriteFileOption$Create$0(option);
    } else if ($writeFile.WriteFileOption$isCreateNew(option)) {
      result.createNew = true;
    } else if ($writeFile.WriteFileOption$isMode(option)) {
      result.mode = $writeFile.WriteFileOption$Mode$0(option);
    } else if ($writeFile.WriteFileOption$isSignal(option)) {
      result.signal = $writeFile.WriteFileOption$Signal$0(option);
    }
  }
  return result;
}

export const write_file_sync: typeof $deno.write_file_sync = (path, data) => {
  return fromThrows(() => {
    Deno.writeFileSync(path, fromBitArray(data));
  });
};

export const write_file_sync_with: typeof $deno.write_file_sync_with = (
  path,
  data,
  options,
) => {
  return fromThrows(() => {
    Deno.writeFileSync(
      path,
      fromBitArray(data),
      toWriteFileOptions(toArray(options)),
    );
  });
};

export const write_text_file_sync: typeof $deno.write_text_file_sync = (
  path,
  data,
) => {
  return fromThrows(() => {
    Deno.writeTextFileSync(path, data);
  });
};

export const write_text_file_sync_with: typeof $deno.write_text_file_sync_with =
  (
    path,
    data,
    options,
  ) => {
    return fromThrows(() => {
      Deno.writeTextFileSync(path, data, toWriteFileOptions(toArray(options)));
    });
  };

export const truncate_sync: typeof $deno.truncate_sync = (name) => {
  return fromThrows(() => {
    Deno.truncateSync(name);
  });
};

export const truncate_to_length_sync: typeof $deno.truncate_to_length_sync = (
  name,
  len,
) => {
  return fromThrows(() => {
    Deno.truncateSync(name, len);
  });
};

type WatchFsOptions = NonNullable<Parameters<typeof Deno.watchFs>["1"]>;

function toWatchFsOptions(
  options: $watchFs.WatchFsOption$[],
): Partial<WatchFsOptions> {
  const result: Partial<WatchFsOptions> = {};
  for (const option of options) {
    if ($watchFs.WatchFsOption$isRecursive(option)) {
      result.recursive = $watchFs.WatchFsOption$Recursive$0(option);
    }
  }
  return result;
}

export const watch_fs: typeof $deno.watch_fs = (paths) => {
  return fromThrows(() => Deno.watchFs(toArray(paths)));
};

export const watch_fs_with: typeof $deno.watch_fs_with = (paths, options) => {
  return fromThrows(() =>
    Deno.watchFs(
      toArray(paths),
      toWatchFsOptions(toArray(options)) as WatchFsOptions,
    )
  );
};

function toSymlinkType(
  instance: $symlink.SymlinkType$,
): Deno.SymlinkOptions["type"] {
  if ($symlink.SymlinkType$isFile(instance)) return "file";
  if ($symlink.SymlinkType$isDir(instance)) return "dir";
  if ($symlink.SymlinkType$isJunction(instance)) return "junction";
  throw new Error("Unknown SymlinkType variant");
}

function toSymlinkOptions(
  options: $symlink.SymlinkOption$[],
): Partial<Deno.SymlinkOptions> {
  const result: Partial<Deno.SymlinkOptions> = {};
  for (const option of options) {
    if ($symlink.SymlinkOption$isType(option)) {
      result.type = toSymlinkType($symlink.SymlinkOption$Type$0(option));
    }
  }
  return result;
}

export const symlink_sync: typeof $deno.symlink_sync = (oldpath, newpath) => {
  return fromThrows(() => {
    Deno.symlinkSync(oldpath, newpath);
  });
};

export const symlink_sync_with: typeof $deno.symlink_sync_with = (
  oldpath,
  newpath,
  options,
) => {
  return fromThrows(() => {
    Deno.symlinkSync(
      oldpath,
      newpath,
      toSymlinkOptions(toArray(options)) as Deno.SymlinkOptions,
    );
  });
};

export const utime_sync: typeof $deno.utime_sync = (path, atime, mtime) => {
  return fromThrows(() => {
    Deno.utimeSync(path, fromTimestamp(atime), fromTimestamp(mtime));
  });
};

export const umask: typeof $deno.umask = () => {
  return fromThrows(() => Deno.umask());
};

export const set_umask: typeof $deno.set_umask = (mask) => {
  return fromThrows(() => Deno.umask(mask));
};

// I/O

export const console_size: typeof $deno.console_size = () => {
  return fromThrows(() => toConsoleSizeType(Deno.consoleSize()));
};

export const inspect: typeof $deno.inspect = (value) => {
  return Deno.inspect(value);
};

export const inspect_with: typeof $deno.inspect_with = (value, options) => {
  return Deno.inspect(value, toInspectOptions(toArray(options)));
};

// Network

export const network_interfaces: typeof $deno.network_interfaces = () => {
  return fromThrows(() =>
    fromArrayMapped(Deno.networkInterfaces(), toNetworkInterfaceInfoType)
  );
};

export const listen: typeof $deno.listen = (port) => {
  return fromThrows(() => Deno.listen({ port }));
};

export const listen_with: typeof $deno.listen_with = (port, options) => {
  return fromThrows(() => Deno.listen(toListenOptions(port, toArray(options))));
};

export const connect: typeof $deno.connect = (port) => {
  return fromPromise(Deno.connect({ port }));
};

export const connect_with: typeof $deno.connect_with = (port, options) => {
  return fromPromise(Deno.connect(toConnectOptions(port, toArray(options))));
};

export const connect_tls: typeof $deno.connect_tls = (port) => {
  return fromPromise(Deno.connectTls({ port }));
};

export const connect_tls_with: typeof $deno.connect_tls_with = (
  port,
  options,
) => {
  return fromPromise(
    Deno.connectTls(toConnectTlsOptions(port, toArray(options))),
  );
};

export const listen_tls: typeof $deno.listen_tls = (port, certifiedKey) => {
  return fromThrows(() =>
    Deno.listenTls(toListenTlsOptions(port, certifiedKey, []))
  );
};

export const listen_tls_with: typeof $deno.listen_tls_with = (
  port,
  certifiedKey,
  options,
) => {
  return fromThrows(() =>
    Deno.listenTls(toListenTlsOptions(port, certifiedKey, toArray(options)))
  );
};

export const start_tls: typeof $deno.start_tls = (conn) => {
  return fromPromise(Deno.startTls(conn, {}));
};

export const start_tls_with: typeof $deno.start_tls_with = (conn, options) => {
  return fromPromise(
    Deno.startTls(conn, toStartTlsOptions(toArray(options))),
  );
};

// DNS

export const resolve_dns: typeof $deno.resolve_dns = (query, recordType) => {
  return fromPromise(
    Deno.resolveDns(query, toRecordType(recordType)).then(fromArray),
  );
};

export const resolve_dns_with: typeof $deno.resolve_dns_with = (
  query,
  recordType,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(
      query,
      toRecordType(recordType),
      toResolveDnsOptionsArray(options),
    ).then(fromArray),
  );
};

export const resolve_dns_caa: typeof $deno.resolve_dns_caa = (query) => {
  return fromPromise(
    Deno.resolveDns(query, "CAA").then((records) =>
      fromArrayMapped(records, toCaaRecord)
    ),
  );
};

export const resolve_dns_caa_with: typeof $deno.resolve_dns_caa_with = (
  query,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(query, "CAA", toResolveDnsOptionsArray(options)).then(
      (records) => fromArrayMapped(records, toCaaRecord),
    ),
  );
};

export const resolve_dns_mx: typeof $deno.resolve_dns_mx = (query) => {
  return fromPromise(
    Deno.resolveDns(query, "MX").then((records) =>
      fromArrayMapped(records, toMxRecord)
    ),
  );
};

export const resolve_dns_mx_with: typeof $deno.resolve_dns_mx_with = (
  query,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(query, "MX", toResolveDnsOptionsArray(options)).then(
      (records) => fromArrayMapped(records, toMxRecord),
    ),
  );
};

export const resolve_dns_naptr: typeof $deno.resolve_dns_naptr = (query) => {
  return fromPromise(
    Deno.resolveDns(query, "NAPTR").then((records) =>
      fromArrayMapped(records, toNaptrRecord)
    ),
  );
};

export const resolve_dns_naptr_with: typeof $deno.resolve_dns_naptr_with = (
  query,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(query, "NAPTR", toResolveDnsOptionsArray(options)).then(
      (records) => fromArrayMapped(records, toNaptrRecord),
    ),
  );
};

export const resolve_dns_soa: typeof $deno.resolve_dns_soa = (query) => {
  return fromPromise(
    Deno.resolveDns(query, "SOA").then((records) =>
      fromArrayMapped(records, toSoaRecord)
    ),
  );
};

export const resolve_dns_soa_with: typeof $deno.resolve_dns_soa_with = (
  query,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(query, "SOA", toResolveDnsOptionsArray(options)).then(
      (records) => fromArrayMapped(records, toSoaRecord),
    ),
  );
};

export const resolve_dns_srv: typeof $deno.resolve_dns_srv = (query) => {
  return fromPromise(
    Deno.resolveDns(query, "SRV").then((records) =>
      fromArrayMapped(records, toSrvRecord)
    ),
  );
};

export const resolve_dns_srv_with: typeof $deno.resolve_dns_srv_with = (
  query,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(query, "SRV", toResolveDnsOptionsArray(options)).then(
      (records) => fromArrayMapped(records, toSrvRecord),
    ),
  );
};

export const resolve_dns_txt: typeof $deno.resolve_dns_txt = (query) => {
  return fromPromise(
    Deno.resolveDns(query, "TXT").then((records) =>
      fromArrayMapped(records, fromArray)
    ),
  );
};

export const resolve_dns_txt_with: typeof $deno.resolve_dns_txt_with = (
  query,
  options,
) => {
  return fromPromise(
    Deno.resolveDns(query, "TXT", toResolveDnsOptionsArray(options)).then(
      (records) => fromArrayMapped(records, fromArray),
    ),
  );
};

// WebSockets

export const upgrade_web_socket: typeof $deno.upgrade_web_socket = (
  request,
) => {
  return fromThrows(() => upgradeWebSocket(request));
};

export const upgrade_web_socket_with: typeof $deno.upgrade_web_socket_with = (
  request,
  options,
) => {
  return fromThrows(() => upgradeWebSocket(request, toArray(options)));
};

// Runtime

export const add_signal_listener: typeof $deno.add_signal_listener = (
  signal,
  handler,
) => {
  return fromThrows(() => {
    Deno.addSignalListener(toSignal(signal), handler);
  });
};

export const chdir: typeof $deno.chdir = (directory) => {
  return fromThrows(() => {
    Deno.chdir(directory);
  });
};

export const cwd: typeof $deno.cwd = () => {
  return fromThrows(() => Deno.cwd());
};

export const exec_path: typeof $deno.exec_path = () => {
  return fromThrows(() => Deno.execPath());
};

export const exit: typeof $deno.exit = () => {
  Deno.exit();
};

export const exit_with: typeof $deno.exit_with = (code) => {
  Deno.exit(code);
};

export const gid: typeof $deno.gid = () => {
  return fromThrows(() => toOption(Deno.gid()));
};

export const hostname: typeof $deno.hostname = () => {
  return fromThrows(() => Deno.hostname());
};

export const loadavg: typeof $deno.loadavg = () => {
  return fromThrows(() => Deno.loadavg() as [number, number, number]);
};

export const memory_usage: typeof $deno.memory_usage = () => {
  return toMemoryUsageType(Deno.memoryUsage());
};

export const os_release: typeof $deno.os_release = () => {
  return fromThrows(() => Deno.osRelease());
};

export const os_uptime: typeof $deno.os_uptime = () => {
  return fromThrows(() => seconds(Deno.osUptime()));
};

export const ref_timer: typeof $deno.ref_timer = (id) => {
  Deno.refTimer(id);
};

export const remove_signal_listener: typeof $deno.remove_signal_listener = (
  signal,
  handler,
) => {
  return fromThrows(() => {
    Deno.removeSignalListener(toSignal(signal), handler);
  });
};

export const system_memory_info: typeof $deno.system_memory_info = () => {
  return fromThrows(() => toSystemMemoryInfoType(Deno.systemMemoryInfo()));
};

export const uid: typeof $deno.uid = () => {
  return fromThrows(() => toOption(Deno.uid()));
};

export const unref_timer: typeof $deno.unref_timer = (id) => {
  Deno.unrefTimer(id);
};

export const args: typeof $deno.args = () => {
  return fromArray(Deno.args);
};

export const build: typeof $deno.build = () => {
  return $build.Build$Build(
    Deno.build.target,
    toArchType(Deno.build.arch),
    toOsType(Deno.build.os),
    Deno.build.vendor,
    toOption(Deno.build.env),
  );
};

export const exit_code: typeof $deno.exit_code = () => {
  return Deno.exitCode;
};

export const set_exit_code: typeof $deno.set_exit_code = (code) => {
  Deno.exitCode = code;
};

export const main_module: typeof $deno.main_module = () => {
  return Deno.mainModule;
};

export const is_no_color: typeof $deno.is_no_color = () => {
  return Deno.noColor;
};

export const pid: typeof $deno.pid = () => {
  return Deno.pid;
};

export const ppid: typeof $deno.ppid = () => {
  return Deno.ppid;
};

export const version: typeof $deno.version = () => {
  return $version.Version$Version(
    Deno.version.deno,
    Deno.version.v8,
    Deno.version.typescript,
  );
};

// Subprocess

export const kill: typeof $deno.kill = (pid) => {
  return fromThrows(() => {
    Deno.kill(pid);
  });
};

export const kill_with: typeof $deno.kill_with = (pid, signal) => {
  return fromThrows(() => {
    Deno.kill(pid, toSignal(signal));
  });
};
