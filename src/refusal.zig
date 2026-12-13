//! Whether a System One server refused a unit for its size, and what that refusal means for the
//! questions it was about. It is the one failure a `--infer` run carries on past: a unit the server
//! would not take leaves its questions unasked while every other unit is still answered.
const std = @import("std");
const assert = @import("assert.zig");
const facts = @import("facts.zig");
const tai = @import("tai");

/// One attempt to ask a unit: whether a request went out, the error the client returned for it, and
/// what tai recorded of the attempt.
pub const Attempt = struct {
    err: anyerror,
    sent: bool,
    d: tai.Client.Diagnostics = .{},
};

/// Whether the server refused `which`, a unit of the --infer run, for its size: HTTP 413, Jev's
/// max_tokens_exceeded, or a System One server naming an "N-token limit" a request went past. Both
/// halves of the wording are wanted: a 400 that mentions "api-token" says nothing about size, and
/// a unit split or skipped on it would be lost silently. A unit refused even as a single question
/// cannot fit a smaller batch, so its questions go unasked and the rest of the run carries on.
pub fn unit(which: *const facts.Unit, f: Attempt) bool {
    if (!f.sent) assert.panic("{s}: asking whether '{s}' was too large to send, though its request succeeded; call unit() only after a failed request", .{ which.path, which.name });
    if (f.d.status == .payload_too_large) return true;
    const named = std.mem.indexOf(u8, f.d.body, "-token") != null and std.mem.indexOf(u8, f.d.body, "limit") != null;
    const refused = f.err == error.BadRequest and (std.mem.indexOf(u8, f.d.body, "max_tokens_exceeded") != null or named);
    if (refused and f.d.status != .bad_request) assert.panic("{s}: '{s}' was refused as too large with HTTP {d}, not 400; tai reports BadRequest only for 400", .{ which.path, which.name, if (f.d.status) |s| @backingInt(s) else 0 });
    return refused;
}
