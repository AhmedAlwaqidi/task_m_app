abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const tasks = '/tasks';
  static const taskNew = '/tasks/new';
  static const taskEdit = '/tasks/:id/edit';
  static String taskEditPath(int id) => '/tasks/$id/edit';
  static const projects = '/projects';
  static const projectTasks = '/projects/:id/tasks';
  static String projectTasksPath(int id) => '/projects/$id/tasks';
  static const profile = '/profile';
}
