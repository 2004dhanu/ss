import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:single_clik/constants/constant_string.dart';
import 'package:single_clik/constants/show_toast.dart';
import 'package:single_clik/services/api.dart';
import 'package:single_clik/utils/shar_preferences.dart';

import '../../Model/on_board_model.dart';

class HomeController extends GetxController
    with GetSingleTickerProviderStateMixin {
  final isLoading = false.obs;
  final isAddLoading = false.obs;
  final isOnBoardingLoading = false.obs;
  final isButtonLoading = false.obs;

  final searchController = TextEditingController().obs;
  FocusNode searchFocusNode = FocusNode();

  late TabController tabController;
  RxInt tabIndex = 0.obs;
  RxInt selectTab = 0.obs;
  RxBool isSearchOpen = false.obs;

  final allList = [].obs;
  final searchAllList = [].obs;
  final allSliderList = [].obs;
  final searchAllSliderList = [].obs;
  final allAdvSliderList = [].obs;
  final searchAllAdvSliderList = [].obs;
  final businessList = [].obs;
  final servicesList = [].obs;
  final allAdvPopUpSliderList = [].obs;

  final categoryList = [].obs;
  final categorySelect = {}.obs;

  final subCategoryList = [].obs;
  final subCategorySelect = {}.obs;

  final priorityTypeSelect = 'Urgent'.obs;

  final inquiryController = TextEditingController().obs;
  RxInt pendingOpenInquiriesCount = 0.obs;
  RxInt receivedUnreadCount = 0.obs;
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void onInit() {
    tabController = TabController(length: 3, vsync: this, initialIndex: 0);
    fetchOnboardApi();
    super.onInit();
  }

  void searchProduct(String query) {
    isLoading(true);
    allList.value = searchAllList
        .where((item) =>
    item['name']
        .toString()
        .trim()
        .toLowerCase()
        .contains(query.toString().trim().toLowerCase()) ||
        item['company_name']
            .toString()
            .trim()
            .toLowerCase()
            .contains(query.toString().trim().toLowerCase()) ||
        item['category']
            .toString()
            .trim()
            .toLowerCase()
            .contains(query.toString().trim().toLowerCase()) ||
        item['subcategory']
            .toString()
            .trim()
            .toLowerCase()
            .contains(query.toString().trim().toLowerCase()))
        .toList();
    debugPrint('All List: ${allList.length}');
    // allSliderList.value = searchAllSliderList
    //     .where(
    //         (item) => item["name"].toLowerCase().contains(query.toLowerCase()))
    //     .toList();
    isLoading(false);
  }

 Future<void> postDashboardApi(String userId) async {
  try {
    isLoading.value = true;
    debugPrint('=== Calling Dashboard API ===');
    debugPrint('URL: ${API.dashboard}');
    
    final response = await http.post(
      Uri.parse(API.dashboard),
      headers: {
        'Authorization': await SharPreferences.getString(SharPreferences.token) ?? '',
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {"user_id": userId},
    );
    
    debugPrint('Dashboard Response Status: ${response.statusCode}');
    debugPrint('Dashboard Response Body (first 500 chars): ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
    
    // Check if response is HTML (server error)
    if (response.body.trim().startsWith('<!DOCTYPE') || 
        response.body.trim().startsWith('<html')) {
      debugPrint('❌ ERROR: Server returned HTML instead of JSON');
      debugPrint('Full HTML response: ${response.body}');
      ShowToast.showToast("Server error. Please try again later.", showSuccess: false);
      return;
    }
    
    final data = json.decode(response.body);
    debugPrint('Dashboard Data: $data');
    
    if (data['code'] == 200) {
      allList.value = data['data'];
    } else {
      debugPrint('API returned error code: ${data['code']}');
      ShowToast.showToast(data['msg'] ?? "Failed to load data", showSuccess: false);
    }
  } catch (e) {
    debugPrint('❌ Dashboard API Error: $e');
    debugPrint('Stack trace: ${StackTrace.current}');
    ShowToast.showToast("Network error. Please try again.", showSuccess: false);
  } finally {
    isLoading.value = false;
  }
}
  Future postBusinessDashboardApi(String? profileType) async {
    try {
      isLoading.value = true;
      final request =
      http.MultipartRequest('POST', Uri.parse(API.dashboardCategories));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      request.fields.addAll({'categories_type': profileType!});

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(">>>>>>>>>>${responseDone.body}");
        List dataList = List.from(responseData['data']);
        List dataList2 = List.from(responseData['data']);
        List finalDataList = [];
        debugPrint('DataList: ${dataList.length},${dataList2.length},${finalDataList.length}');
        dataList.removeWhere((element) => element['member_count'] == null || element['member_count'] == 0,);
        debugPrint('DataList: ${dataList.length},${dataList2.length},${finalDataList.length}');
        dataList2.removeWhere((element) => element['member_count'] != null && element['member_count'] != 0,);
        debugPrint('Data List: ${dataList.length},${dataList2.length},${finalDataList.length}');
        finalDataList.addAll(dataList);
        finalDataList.addAll(dataList2);
        if (profileType == "0") {
          businessList.value = finalDataList;
          // businessList.removeWhere((element) => element['member_count'] == 0 || element['member_count'] == null,);
        } else if (profileType == "1") {
          servicesList.value = finalDataList;
          // servicesList.removeWhere((element) => element['member_count'] == 0 || element['member_count'] == null,);
        }
        isLoading.value = false;
      } else {
        isLoading.value = false;
        // ShowToast.showToast(
        //   responseData['msg'] ?? 'Something went wrong.',
        //   showSuccess: false,
        // );
      }
    }
    // on TimeoutException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // } on SocketException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // }
    catch (e) {
      isLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
  }

  Future<void> postDashboardSliderApi(String? profileType) async {
    try {
      isLoading.value = true;
      final request = http.MultipartRequest('POST', Uri.parse(API.slider));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      request.fields.addAll({'profile_type': profileType!});

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);

      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(responseDone.body);
        if (responseData['code'] == 200) {
          if (profileType == "") {
            allSliderList.value = responseData['data'] ?? [];
            searchAllSliderList.value = responseData['data'] ?? [];
          }
          isLoading.value = false;
        } else {
          isLoading.value = false;
          // ShowToast.showToast(
          //   responseData['msg'] ?? 'Something went wrong.',
          //   showSuccess: false,
          // );
        }
      } else {
        isLoading.value = false;
        // ShowToast.showToast(
        //   ConstantString.somethingWantWrongMsg,
        //   showSuccess: false,
        // );
      }
    }
    // on TimeoutException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // } on SocketException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // }
    catch (e) {
      isLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
  }

  Future<void> postDashboardAdvSliderApi() async {
    try {
      isLoading.value = true;
      final request = http.MultipartRequest('POST', Uri.parse(API.advSlider));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      // request.fields.addAll({'profile_type': profileType!});

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);

      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(responseDone.body);
        if (responseData['code'] == 200) {
          allAdvSliderList.value = responseData['data'] ?? [];
          searchAllAdvSliderList.value = responseData['data'] ?? [];
          isLoading.value = false;
        } else {
          isLoading.value = false;
          // ShowToast.showToast(
          //   responseData['msg'] ?? 'Something went wrong.',
          //   showSuccess: false,
          // );
        }
      } else {
        isLoading.value = false;
        // ShowToast.showToast(
        //   ConstantString.somethingWantWrongMsg,
        //   showSuccess: false,
        // );
      }
    }
    // on TimeoutException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // } on SocketException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // }
    catch (e) {
      isLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
  }

  Future<void> postDashboardAdvPopUpSliderApi() async {
    try {
      isLoading.value = true;
      final request =
      http.MultipartRequest('POST', Uri.parse(API.advPopUpSlider));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);

      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(responseDone.body);
        if (responseData['code'] == 200) {
          allAdvPopUpSliderList.value = responseData['data'] ?? [];
          isLoading.value = false;
        } else {
          isLoading.value = false;
          // ShowToast.showToast(
          //   responseData['msg'] ?? 'Something went wrong.',
          //   showSuccess: false,
          // );
        }
      } else {
        isLoading.value = false;
        // ShowToast.showToast(
        //   ConstantString.somethingWantWrongMsg,
        //   showSuccess: false,
        // );
      }
    }
    // on TimeoutException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // } on SocketException catch (e) {
    //   isLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // }
    catch (e) {
      isLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
  }
  Rx<OnBoardModel> onBoardList = OnBoardModel().obs;
  Future postCategoriesApi() async {
    try {
      isAddLoading.value = true;
      final request = http.MultipartRequest('POST', Uri.parse(API.categories));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(">>>>>>>>>>> ${responseDone.body}");
        categoryList.value = responseData['data'];
        // if (categoryList.isNotEmpty) {
        //   categorySelect.value = categoryList[0];
        //   postSubCategoriesApi(categorySelect['id'].toString());
        // }
        isAddLoading.value = false;
      } else {
        isAddLoading.value = false;
        // ShowToast.showToast(
        //   responseData['msg'] ?? 'Something went wrong.',
        //   showSuccess: false,
        // );
      }
    }
    // on TimeoutException catch (e) {
    //   isAddLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // } on SocketException catch (e) {
    //   isAddLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // }
    catch (e) {
      isAddLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
  }
  Future fetchOnboardApi() async {
    try {
      isOnBoardingLoading.value = true;
      debugPrint(API.onboard);
      final request = http.MultipartRequest('POST', Uri.parse(API.onboard));
      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      debugPrint(">>>>>>>>>>> ${responseDone.body}");

      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        onBoardList.value = OnBoardModel.fromJson(responseData);
        isOnBoardingLoading.value = false;
      } else {
        isOnBoardingLoading.value = false;
      }
    }
    catch (e) {
      isOnBoardingLoading.value = false;
      debugPrint(e.toString());
    }
  }

  Future<void> postSubCategoriesApi(String? categoryId) async {
    try {
      isAddLoading.value = true;
      final request =
      http.MultipartRequest('POST', Uri.parse(API.subcategories));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      request.fields.addAll({'category_id': categoryId!});

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(">>>>sub>>>>>>> ${responseDone.body}");
        subCategoryList.value = responseData['data'];
        // if (subCategoryList.isNotEmpty) {
        //   subCategorySelect.value = subCategoryList[0];
        // }

        isAddLoading.value = false;
      } else {
        isAddLoading.value = false;
        // ShowToast.showToast(
        //   responseData['msg'] ?? 'Something went wrong.',
        //   showSuccess: false,
        // );
      }
    }
    // on TimeoutException catch (e) {
    //   isAddLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // } on SocketException catch (e) {
    //   isAddLoading.value = false;
    //   ShowToast.showToast(
    //     e.message.toString(),
    //     showSuccess: false,
    //   );
    // }
    catch (e) {
      isAddLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
  }

  Future<List> postSubCategoriesListApiLis(String? categoryId) async {
    List subCategoryDataList = [];
    try {
      final request =
      http.MultipartRequest('POST', Uri.parse(API.subcategories));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      request.fields.addAll({'category_id': categoryId!});

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(">>>>sub>>>>>>> ${responseDone.body}");
        subCategoryDataList = responseData['data'];
        // if (subCategoryList.isNotEmpty) {
        //   subCategorySelect.value = subCategoryList[0];
        // }

        // isAddLoading.value = false;
      }
    } on Error catch (e) {
      // isAddLoading.value = false;
      // ShowToast.showToast(
      //   'Something went wrong.',
      //   showSuccess: false,
      // );
      debugPrint(e.toString());
    }
    return subCategoryDataList;
  }

  Future postCreateEnquiryApi(Map<String, String> bodyParams) async {
    try {
      isButtonLoading.value = true;
      final request =
      http.MultipartRequest('POST', Uri.parse(API.createEnquiry));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      request.fields.addAll(bodyParams);

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(">>>>sub>>>>>>> ${responseDone.body}");
        if (responseData['code'] == 200) {
          getSentEnquiriesUnreadCount('1');
          ShowToast.showToast(
            responseData['msg'] ?? ConstantString.dataSubmittedSuccessfullyMsg,
            showSuccess: true,
          );
          Get.back();

          isButtonLoading.value = false;
        } else {
          isButtonLoading.value = false;
          ShowToast.showToast(
            responseData['msg'] ?? ConstantString.somethingWantWrongMsg,
            showSuccess: false,
          );
        }
      } else {
        isButtonLoading.value = false;
        ShowToast.showToast(
          ConstantString.somethingWantWrongMsg,
          showSuccess: false,
        );
      }
    } on TimeoutException catch (e) {
      isButtonLoading.value = false;
      ShowToast.showToast(
        e.message.toString(),
        showSuccess: false,
      );
    } on SocketException catch (e) {
      isButtonLoading.value = false;
      ShowToast.showToast(
        e.message.toString(),
        showSuccess: false,
      );
    } catch (e) {
      isButtonLoading.value = false;
      ShowToast.showToast(
        ConstantString.somethingWantWrongMsg,
        showSuccess: false,
      );
      debugPrint(e.toString());
    }
  }

  Future<void> getSentEnquiriesUnreadCount(String? enquiriesType) async {
    // pendingOpenInquiriesCount.value = 0;
    try {
      // isLoading.value = true;
      final request =
      http.MultipartRequest('POST', Uri.parse(API.enquirySentCount));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      debugPrint(responseDone.body);

      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(responseDone.body);
        // if (enquiriesType == "1") {
        pendingOpenInquiriesCount.value = ((responseData['data'] ?? 0) as int);
        // }
        // else if (enquiriesType == "2") {
        //   closeSentList.value = responseData['data'];
        // }
        // isLoading.value = false;
      }
      // else {
      //   isLoading.value = false;
      //   ShowToast.showToast(responseData['msg'] ?? 'Something went wrong.',showSuccess: false,);
      // }
    } on Error catch (e) {
      debugPrint("Error: $e");
      // isLoading.value = false;
      // ShowToast.showToast('Something went wrong.',showSuccess: false,);
      // debugPrint(e.toString());
    }

    await getReceivedEnquiriesUnreadCount();
  }

  Future<void> getReceivedEnquiriesUnreadCount() async {
    try {
      /// Open Receive
      int openCount = 0;
      final request =
      http.MultipartRequest('POST', Uri.parse(API.enquiryReceivedCount));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      request.fields.addAll({'enquiries_type': '1'});

      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);
      debugPrint(responseDone.body);
      if (res.statusCode == 200) {
        final responseData = json.decode(responseDone.body);
        debugPrint(responseDone.body);
        // List openDataList = responseData['data'] ?? [];
        openCount = ((responseData['data'] ?? 0) as int);
      }

      receivedUnreadCount.value = openCount;
    } on Error catch (e) {
      debugPrint("Error: $e");
      // isLoading.value = false;
      // ShowToast.showToast('Something went wrong.',showSuccess: false,);
      // debugPrint(e.toString());
    }
  }

  RxMap userData = {}.obs;

  Future postFetchProfileApi() async {
    try {
      final request =
      http.MultipartRequest('POST', Uri.parse(API.fetchProfile));
      request.headers.addAll({
        'Authorization': 'Bearer ${await SharPreferences.getString(SharPreferences.token)}',
      });
      var res = await request.send();
      var responseDone = await http.Response.fromStream(res);

      if (res.statusCode == 200) {
        debugPrint("datagram${jsonDecode(responseDone.body)}");
        // final responseData = jsonDecode(responseDone.body);
        // print("datagram"+responseData);
        userData.value = jsonDecode(responseDone.body)["data"][0] ?? jsonDecode(responseDone.body)["data"] ?? {};
        debugPrint('data: $userData');
        // setState(() {});
      } else {
        userData.value = {};
        // ShowToast.showToast(responseData['msg'] ?? 'Something went wrong.',showSuccess: false,);
      }
    } on TimeoutException catch (e) {
      debugPrint("Error: $e");
      userData.value = {};
      // ShowToast.showToast(e.message.toString(),showSuccess: false,);
    } on SocketException catch (e) {
      debugPrint("Error: $e");
      userData.value = {};
      // ShowToast.showToast(e.message.toString(),showSuccess: false,);
    } on Error catch (e) {
      userData.value = {};
      // ShowToast.showToast('Something went wrong.',showSuccess: false,);
      debugPrint(e.toString());
    }
  }
}
