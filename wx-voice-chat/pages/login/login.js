const api = require('../../utils/api')
const auth = require('../../utils/auth')

Page({
  data: {
    loading: false,
  },

  onLoad() {
    // 已登录则直接跳转
    if (auth.isLoggedIn()) {
      wx.redirectTo({ url: '/pages/chat/chat' })
    }
  },

  async onLogin() {
    if (this.data.loading) return
    this.setData({ loading: true })

    try {
      // 1. 获取微信 code
      const loginRes = await new Promise((resolve, reject) => {
        wx.login({
          success: resolve,
          fail: reject,
        })
      })

      if (!loginRes.code) {
        wx.showToast({ title: '微信登录失败', icon: 'none' })
        return
      }

      // 2. 发送到后端换取 JWT
      const res = await api.wxLogin(loginRes.code)

      // 3. 保存登录态
      auth.saveLogin(res.token, res.nickname)

      // 4. 跳转到聊天页
      wx.redirectTo({ url: '/pages/chat/chat' })
    } catch (err) {
      wx.showToast({
        title: err.message || '登录失败',
        icon: 'none',
        duration: 3000,
      })
    } finally {
      this.setData({ loading: false })
    }
  },
})
