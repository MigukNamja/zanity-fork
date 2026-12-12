//! Whether a request to a System One server was refused for its size. It is the one failure a
//! `--infer` run carries on past: a unit the server would not take, however it was asked, leaves
//! its questions unasked while every other unit is still answered.
const std = @import("std");
const assert = @import("assert.zig");
const tai = @import("tai");

/// Whether a request was refused for its size: HTTP 413, Jev's max_tokens_exceeded, or a System
/// One server naming an "N-token limit" a request went past. Both halves are wanted: a 400
/// mentioning "api-token" says nothing about size, and halving or skipping on it would lose a
/// unit silently.
pub fn request(d: tai.Client.Diagnostics, err: anyerror) bool {
    if (d.status == .payload_too_large) return true;
    const named = std.mem.indexOf(u8, d.body, "-token") != null and std.mem.indexOf(u8, d.body, "limit") != null;
    return err == error.BadRequest and (std.mem.indexOf(u8, d.body, "max_tokens_exceeded") != null or named);
}

/// A failed request: the error the client returned for it, whether a request went out at all, and
/// what tai recorded of the attempt.
pub const Failure = struct {
    err: anyerror,
    asked: bool,
    d: tai.Client.Diagnostics = .{},
};

/// Whether a unit was refused for its size even sent as a single question, which no smaller batch
/// can undo. `path` and `name` name the unit only so the panics can say which one went unasked.
pub fn unit(path: []const u8, name: []const u8, f: Failure) bool {
    if (!f.asked) assert.panic("{s}: asking whether '{s}' was too large to send, though its request succeeded; call unit() only after a failed request", .{ path, name });
    if (f.d.status == .payload_too_large) return true;
    const refused = request(f.d, f.err);
    if (refused and f.d.status != .bad_request) assert.panic("{s}: '{s}' was refused as too large with HTTP {d}, not 400; tai reports BadRequest only for 400", .{ path, name, if (f.d.status) |s| @backingInt(s) else 0 });
    return refused;
}
