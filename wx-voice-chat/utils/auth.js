/**
 * 登录态管理工具
 */

function saveLogin(token, nickname) {
  wx.setStorageSync('token', token)
  wx.setStorageSync('nickname', nickname || '')
  const app = getApp()
  if (app) {
    app.globalData.token = token
    app.globalData.nickname = nickname
    app.globalData.isLoggedIn = true
  }
}

function clearLogin() {
  wx.removeStorageSync('token')
  wx.removeStorageSync('nickname')
  const app = getApp()
  if (app) {
    app.globalData.token = null
    app.globalData.nickname = null
    app.globalData.isLoggedIn = false
  }
}

function isLoggedIn() {
  return !!wx.getStorageSync('token')
}

module.exports = { saveLogin, clearLogin, isLoggedIn }
