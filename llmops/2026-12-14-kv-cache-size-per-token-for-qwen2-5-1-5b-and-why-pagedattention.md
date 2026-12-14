# KV cache size per token for Qwen2.5-1.5B and why PagedAttention

**Date:** 2026-12-14 · **Topic:** llmops

## What I learned

Every token keeps one key and one value vector per KV head in every layer, so the cost per token is `2 × layers × kv_heads × head_dim × bytes`. For Qwen2.5-1.5B in bf16 that is 2 × 28 × 2 × 128 × 2 = 28,672 bytes, or 28 KiB a token. Grouped-query attention does a lot of the work here: the 12 query heads share 2 KV heads, so the cache is 6× smaller than full multi-head attention (168 KiB a token). Even so, one 32K-token sequence needs 896 MiB, which is about a third of the model's ~3.1 GB of weights.

That is why PagedAttention exists. A server that reserves one contiguous KV region per request has to reserve for the longest possible sequence. A reply that stops at 500 tokens uses 14 MiB of an 896 MiB reservation, and the vLLM paper measured existing systems using only 20–38% of their KV memory for real token states. vLLM instead splits the cache into fixed blocks (16 tokens here, so 448 KiB) and keeps a block table that maps each sequence's logical blocks to physical ones, the way an OS pages memory. A sequence wastes at most one partly filled block, and sequences can share blocks for a common prompt prefix (copy-on-write), so more requests fit in a batch.

## Snippet

```python
# From Qwen/Qwen2.5-1.5B config.json
layers, q_heads, kv_heads, hidden = 28, 12, 2, 1536
head_dim = hidden // q_heads                       # 128
bytes_per_token = 2 * layers * kv_heads * head_dim * 2  # K and V, bf16
print(bytes_per_token)                             # 28672 = 28 KiB
print(bytes_per_token * 32_768 / 2**20)            # 896.0 MiB for a 32K sequence
print(2 * layers * q_heads * head_dim * 2 // 1024) # 168 KiB/token without GQA
```

## Source

- <https://huggingface.co/Qwen/Qwen2.5-1.5B/blob/main/config.json>
- <https://arxiv.org/abs/2309.06180> (Efficient Memory Management for Large Language Model Serving with PagedAttention)
