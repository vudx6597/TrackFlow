#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <stdio.h>
int main(){
void *h=dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",2);
CFArrayRef (*list)(void)=dlsym(h,"MTDeviceCreateList");
int (*family)(const void*,int*)=dlsym(h,"MTDeviceGetFamilyID");
int (*builtin)(const void*)=dlsym(h,"MTDeviceIsBuiltIn");
CFArrayRef a=list();
for(int i=0;a && i<CFArrayGetCount(a);i++){
const void *p=CFArrayGetValueAtIndex(a,i); int f=0;int r=family(p,&f);
int (*dims)(const void*,int*,int*)=dlsym(h,"MTDeviceGetSensorSurfaceDimensions");int w=0,y=0;dims(p,&w,&y);printf("%d x %d ",w,y);
printf("family=%d r=%d builtin=%d\n",f,r,builtin(p));}}
