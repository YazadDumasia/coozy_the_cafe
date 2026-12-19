abstract class HomeRemoteDataSource {
  Future<String> fetchHomeData();
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  @override
  Future<String> fetchHomeData() async {
    return 'Welcome to Coozy the Cafe!';
  }
}
