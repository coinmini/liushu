App({
  globalData: {
    token: null,
    nickname: null,
    isLoggedIn: false,
  },

  onLaunch() {
    // 尝试恢复登录态
    const token = wx.getStorageSync('token')
    const nickname = wx.getStorageSync('nickname')
    if (token) {
      this.globalData.token = token
      this.globalData.nickname = nickname
      this.globalData.isLoggedIn = true
    }
  },
})
