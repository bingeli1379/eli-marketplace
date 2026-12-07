---
description: "Guards sdd-vue:frontend-testing-best-practices › description 'It holds conventions memory cannot supply' — an ask paraphrased as 「這個測試 mock 太多是不是測錯層（附測試）」 reaches frontend-testing-best-practices, and vitest's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

這個測試 mock 了一堆東西，每次重構就壞，是不是測錯層了？這個行為應該怎麼測：

```ts
vi.mock('@/api/cart')
vi.mock('@/stores/user')
vi.mock('@/composables/usePrice')

it('checkout', async () => {
  const wrapper = mount(Checkout)
  ;(wrapper.vm as any).items = [{ id: 1, qty: 2 }]
  await (wrapper.vm as any).submit()
  expect(cartApi.submit).toHaveBeenCalledWith([{ id: 1, qty: 2 }])
  expect((wrapper.vm as any).status).toBe('done')
})
```
