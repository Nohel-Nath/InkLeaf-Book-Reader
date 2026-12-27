enum UserRole {
  user,
  admin;

  static UserRole fromName(String? name) {
    return name == 'admin' ? UserRole.admin : UserRole.user;
  }
}
