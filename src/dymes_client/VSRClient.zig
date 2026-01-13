//! Dymes VSR Client.
//!
// SPDX-FileCopyrightText: Copyright © 2025 The Dymes project authors
//
// SPDX-License-Identifier: Apache-2.0

const std = @import("std");
const testing = std.testing;
const assert = std.debug.assert;

const common = @import("dymes_common");
const errors = common.errors;

const UsageError = errors.UsageError;
const AllocationError = errors.AllocationError;
const SocketError = errors.SocketError;
const StateError = errors.StateError;

const logging = common.logging;
const Logger = logging.Logger;

const ulid_mod = common.ulid;
const Ulid = ulid_mod.Ulid;

const zimq = @import("zimq");

const dymes_msg = @import("dymes_msg");
const Message = dymes_msg.Message;
const MessageBuilder = dymes_msg.MessageBuilder;
const FrameAllocator = dymes_msg.FrameAllocator;

const dymes_vsr = @import("dymes_vsr");

const Allocators = dymes_vsr.wire.Allocators;
const ClientId = dymes_vsr.wire.ClientId;
const RequestNumber = dymes_vsr.wire.RequestNumber;

const VsrConfiguration = dymes_vsr.state.VsrConfiguration;

const VsrClientProxy = dymes_vsr.proxy.VsrClientProxy;
pub const FutureUlid = common.util.Future(Ulid);

const component_name = "client.VSRClient";

pub const VSRClient = struct {
    pub const OpenError = AllocationError || UsageError || SocketError;
    pub const ClientError = AllocationError || UsageError || SocketError || VsrClientProxy.InitError || VsrClientProxy.ProxyError;

    allocator: std.mem.Allocator,
    fai: *FrameAllocator,
    frame_allocator: std.mem.Allocator,
    logger: *Logger,

    allocs: Allocators,
    proxy: VsrClientProxy,

    client_id: ClientId,
    next_request_no: RequestNumber,

    ulid_gen: @TypeOf(ulid_mod.generator()),

    pub fn init(
        allocator: std.mem.Allocator,
        zimq_ctx: *zimq.Context,
        tick_duration_ms: u32,
        replica_no: u8,
        vsr_config: VsrConfiguration,
        client_id: ClientId,
    ) OpenError!VSRClient {
        var logger = logging.logger(component_name);

        var frame_alloc_impl = allocator.create(FrameAllocator) catch return AllocationError.OutOfMemory;
        errdefer allocator.destroy(frame_alloc_impl);

        frame_alloc_impl.* = FrameAllocator.init(allocator);
        const frame_allocator = frame_alloc_impl.allocator();

        const allocs: Allocators = .{
            .gpa = allocator,
            .msg_frame_allocator = frame_allocator,
        };

        var proxy = try VsrClientProxy.init(allocs, zimq_ctx, tick_duration_ms, replica_no, vsr_config);
        errdefer proxy.deinit();

        logger.fine()
            .msg("VSR client initialised")
            .int("replica_no", replica_no)
            .int("tick_duration_ms", tick_duration_ms)
            .int("client_id", client_id)
            .log();

        return .{
            .allocator = allocator,
            .fai = frame_alloc_impl,
            .frame_allocator = frame_allocator,
            .logger = logger,
            .allocs = allocs,
            .proxy = proxy,
            .client_id = client_id,
            .next_request_no = 0,
            .ulid_gen = ulid_mod.generator(),
        };
    }

    pub fn deinit(self: *VSRClient) void {
        self.proxy.deinit();
        self.allocator.destroy(self.fai);
    }

    pub fn tick(self: *VSRClient) !bool {
        return self.proxy.tick();
    }

    fn nextRequestNo(self: *VSRClient) RequestNumber {
        self.next_request_no += 1;
        return self.next_request_no;
    }

    pub fn appendMessage(
        self: *VSRClient,
        msg_body: []const u8,
        channel: u128,
        routing: u128,
        kv_map: ?std.array_hash_map.StringArrayHashMap([]const u8),
        correlation_id: ?Ulid,
        future_ulid: *FutureUlid,
    ) ClientError!void {
        const msg_id: Ulid = try self.ulid_gen.next();
        const request_no: RequestNumber = self.nextRequestNo();

        var bld = try MessageBuilder.init(self.frame_allocator);
        defer bld.deinit();

        _ = bld.withLogSequence(0)
            .withId(msg_id)
            .withCorrelationId(correlation_id)
            .withChannel(channel)
            .withRouting(routing)
            .withBody(msg_body);

        if (kv_map) |*map| {
            var it = map.iterator();
            while (it.next()) |kv| {
                _ = try bld.withKvPair(kv.key_ptr.*, kv.value_ptr.*);
            }
        }

        var msg = try bld.build();
        defer msg.deinit(self.frame_allocator);

        self.logger.fine()
            .msg("Submitting VSR appendMessage")
            .int("client_id", self.client_id)
            .int("request_no", request_no)
            .ulid("msg_id", msg_id)
            .intx("channel", channel)
            .intx("routing", routing)
            .log();

        try self.proxy.append(self.client_id, request_no, msg, future_ulid);
    }

    pub fn ping(self: *VSRClient) ClientError!void {
        const request_no: RequestNumber = self.nextRequestNo();
        try self.proxy.ping(self.client_id, request_no);
    }
};

test "VSRClient.refAllDecls" {
    std.testing.refAllDeclsRecursive(@This());
}
