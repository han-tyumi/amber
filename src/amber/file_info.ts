import * as $fileInfo from "$/amber/amber/file_info.mjs";
import { mapOption, toOption } from "~/utils/option.ts";
import { toTimestamp } from "~/utils/time.ts";

export function toGleamFileInfo(fileInfo: Deno.FileInfo): $fileInfo.FileInfo {
  return $fileInfo.FileInfo$FileInfo(
    fileInfo.isFile,
    fileInfo.isDirectory,
    fileInfo.isSymlink,
    fileInfo.size,
    mapOption(fileInfo.mtime, toTimestamp),
    mapOption(fileInfo.atime, toTimestamp),
    mapOption(fileInfo.birthtime, toTimestamp),
    fileInfo.dev,
    toOption(fileInfo.ino),
    toOption(fileInfo.mode),
    toOption(fileInfo.nlink),
    toOption(fileInfo.uid),
    toOption(fileInfo.gid),
    toOption(fileInfo.rdev),
    toOption(fileInfo.blksize),
    toOption(fileInfo.blocks),
    toOption(fileInfo.isBlockDevice),
    toOption(fileInfo.isCharDevice),
    toOption(fileInfo.isFifo),
    toOption(fileInfo.isSocket),
  );
}
