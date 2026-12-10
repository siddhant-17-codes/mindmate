import 'package:mindmate/controllers/task_controller.dart';
import 'package:mindmate/services/custom_colors.dart';
import 'package:mindmate/services/size_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:mindmate_core/mindmate_core.dart';

class TaskList extends GetView<TaskListController> {
  final int? index;
  const TaskList({super.key, this.index});

  void _showAddDialog({required context}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Add Task',
            style: Theme.of(context).textTheme.headlineMedium!.copyWith(
              fontFamily: 'JekoBold',
              color: Colors.black,
              fontSize: SizeConfig.safeVertical! * 0.02,
            ),
          ),
          content: TextField(
            autofocus: true,
            controller: controller.task,
            inputFormatters: [
              LengthLimitingTextInputFormatter(plannerMaxTextChars),
            ],
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              fontFamily: 'JekoBold',
              color: Colors.black,
              fontSize: SizeConfig.safeVertical! * 0.02,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancel',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontFamily: 'JekoBold',
                  color: Colors.black,
                  fontSize: SizeConfig.safeVertical! * 0.02,
                ),
              ),
              onPressed: () {
                Get.back();
                controller.task.clear();
              },
            ),
            TextButton(
              child: Text(
                'Add',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontFamily: 'JekoBold',
                  color: Colors.black,
                  fontSize: SizeConfig.safeVertical! * 0.02,
                ),
              ),
              onPressed: () {
                final added = controller.addTask(controller.task.text);
                Get.back();
                if (!added && controller.task.text.trim().isNotEmpty) {
                  Get.snackbar(
                    'List is full',
                    'You can keep up to $plannerMaxTasks tasks. '
                        'Delete one to add another.',
                  );
                }
                controller.task.clear();
              },
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog({required context, required index}) {
    final TextEditingController textEditingController = TextEditingController(
      text: controller.tasks[index!].text,
    );
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Edit Task',
            style: Theme.of(context).textTheme.headlineMedium!.copyWith(
              fontFamily: 'JekoBold',
              color: Colors.black,
              fontSize: SizeConfig.safeVertical! * 0.02,
            ),
          ),
          content: TextField(
            autofocus: true,
            controller: textEditingController,
            inputFormatters: [
              LengthLimitingTextInputFormatter(plannerMaxTextChars),
            ],
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              fontFamily: 'JekoBold',
              color: Colors.black,
              fontSize: SizeConfig.safeVertical! * 0.02,
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancel',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontFamily: 'JekoBold',
                  color: Colors.black,
                  fontSize: SizeConfig.safeVertical! * 0.02,
                ),
              ),
              onPressed: () {
                Get.back();
                controller.task.clear();
              },
            ),
            TextButton(
              child: Text(
                'Edit',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontFamily: 'JekoBold',
                  color: Colors.black,
                  fontSize: SizeConfig.safeVertical! * 0.02,
                ),
              ),
              onPressed: () {
                controller.renameTask(index!, textEditingController.text);
                Get.back();
                controller.task.clear();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: NestedScrollView(
        headerSliverBuilder:
            (context, innerBoxIsScrolled) => [
              SliverAppBar(
                toolbarHeight: SizeConfig.safeVertical! * 0.15,
                backgroundColor: Colors.transparent,
                elevation: 0,
                centerTitle: true,
                flexibleSpace: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                      'assets/memphis.png',
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SvgPicture.asset(
                        'assets/text/increase-productivity.svg',
                        fit: BoxFit.contain,
                        width: SizeConfig.safeHorizontal! * 0.8,
                      ),
                    ),
                    Transform(
                      transform: Matrix4.translationValues(
                        0,
                        SizeConfig.safeVertical! * 0.12,
                        0,
                      ),
                      child: Center(
                        child: Text(
                          'Tasklist to priortise, focus and get direction',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium!.copyWith(
                            color: const Color.fromRGBO(158, 158, 158, 1),
                            fontFamily: 'JekoBold',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
        body: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.only(top: SizeConfig.safeVertical! * 0.02),
            child: Column(
              children: <Widget>[
                Obx(
                  () =>
                      controller.loadFailed.value
                          ? _loadFailed(context)
                          : controller.isLoading.value &&
                              controller.tasks.isEmpty
                          ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          )
                          : const SizedBox.shrink(),
                ),
                Obx(
                  () => ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    scrollDirection: Axis.vertical,
                    shrinkWrap: true,
                    itemBuilder:
                        (context, index) => Dismissible(
                          key: UniqueKey(),
                          background: Container(
                            color: CustomColors.appGreen,
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) {
                            final removed = controller.tasks.removeAt(index);
                            Get.closeAllSnackbars();
                            Get.snackbar(
                              'Task removed',
                              removed.text ?? '',
                              snackPosition: SnackPosition.BOTTOM,
                              duration: const Duration(seconds: 5),
                              mainButton: TextButton(
                                onPressed: () {
                                  final at =
                                      index > controller.tasks.length
                                          ? controller.tasks.length
                                          : index;
                                  controller.tasks.insert(at, removed);
                                  Get.closeAllSnackbars();
                                },
                                child: const Text('Undo'),
                              ),
                            );
                          },
                          child: ListTile(
                            title: Text(
                              controller.tasks[index].text!,
                              style:
                                  controller.tasks[index].done
                                      ? const TextStyle(
                                        color: Colors.green,
                                        decoration: TextDecoration.lineThrough,
                                        fontFamily: 'JekoBold',
                                      )
                                      : const TextStyle(
                                        fontFamily: 'JekoBold',
                                        color: Colors.black,
                                      ),
                            ),
                            trailing: IconButton(
                              onPressed:
                                  () => {
                                    _showEditDialog(
                                      context: context,
                                      index: index,
                                    ),
                                  },
                              icon: const Icon(Icons.edit),
                            ),
                            leading: Checkbox(
                              activeColor: CustomColors.appGreen,
                              value: controller.tasks[index].done,
                              onChanged: (newValue) {
                                var task = controller.tasks[index];
                                task.done = newValue!;
                                controller.tasks[index] = task;
                              },
                            ),
                          ),
                        ),
                    itemCount: controller.tasks.length,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: Obx(
        () =>
            controller.loadFailed.value
                ? const SizedBox.shrink()
                : FloatingActionButton(
                  onPressed: () {
                    _showAddDialog(context: context);
                  },
                  backgroundColor: CustomColors.appGreen,
                  child: const Icon(Icons.add),
                ),
      ),
    );
  }

  Widget _loadFailed(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            "Couldn't load your tasks. Check your connection and try again.",
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              fontFamily: 'JekoBold',
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: controller.retry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
