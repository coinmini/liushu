module.exports = {
  BASE_URL: 'https://xcx.moymi.cn',
  API_PREFIX: '/api',

  get AUTH_URL() {
    return this.BASE_URL + this.API_PREFIX + '/auth'
  },
  get CHAT_URL() {
    return this.BASE_URL + this.API_PREFIX + '/chat'
  },
}
